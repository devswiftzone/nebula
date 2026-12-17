import HTTPTypes
import NebulaVapor
import Testing
import Vapor
import VaporTesting

/// What the tests check in a response, the same for Vapor 4 and Vapor 5.
/// Shared with ActionAuthorizationBoundaryTests in this module.
struct TestResponse {
    var status: UInt
    var body: String
    var header: (String) -> String?
}

/// Sends requests to the test app: `get(path, headers)` for a GET, `get.post(path, form:)`
/// for a URL-encoded POST.
struct TestClient: Sendable {
    let send:
        @Sendable (_ method: String, _ path: String, _ headers: [String: String], _ body: String?) async throws ->
            TestResponse

    func callAsFunction(_ path: String, _ headers: [String: String]) async throws -> TestResponse {
        try await send("GET", path, headers, nil)
    }

    func post(_ path: String, form: String) async throws -> TestResponse {
        try await send("POST", path, ["Content-Type": "application/x-www-form-urlencoded"], form)
    }
}

/// Counts the action runs, so the tests can see them.
private actor ActionCounter {
    var total = 0
    func add(_ amount: Int) { total += amount }
}

private let actionCounter = ActionCounter()

private let actions: [any ServerAction] = [
    Action("count.add", input: Int.self) { amount, _ in await actionCounter.add(amount) },
    Action(responding: "greet") { context in
        .html(htmx: HXResponse().trigger("greeted")) { P("Hi, \(context.form["name"] ?? "")") }
    },
    Action(responding: "whoami") { context in
        .html { P(context.request.parameters.get("action") ?? "") }
    },
]

private enum NameForm {
    static let name = FormField("name", label: "Name", rules: [.required])
}

private struct GreetingPage: HTMLPage {
    var name: String

    var body: some HTML {
        H1("Hello, \(name)")
    }
}

extension LiveChannel {
    fileprivate static let greeting: LiveChannel = "greeting"
}

/// A scope-deriving closure that fails, to see the connection refused.
private struct ScopeError: Error {}

/// An error an authorize check throws, to see the action refused.
private struct AuthError: Error {}

/// Reads a request header, the same for Vapor 4 and Vapor 5.
func header(_ request: Request, _ name: String) -> String? {
    #if Vapor5 && canImport(NIOHTTPServer)
    HTTPField.Name(name).flatMap { request.headers[$0] }
    #else
    request.headers.first(name: name)
    #endif
}

/// Derives a live scope from the X-Scope header, the same for Vapor 4 and Vapor 5.
private func scopeFromHeader(_ request: Request) -> String? {
    #if Vapor5 && canImport(NIOHTTPServer)
    request.headers[HTTPField.Name("X-Scope")!]
    #else
    request.headers.first(name: "X-Scope")
    #endif
}

/// How long to wait between checks for live clients to register with the hub.
private let connectPollInterval: Duration = .milliseconds(10)
/// How many checks to allow before declaring the expected connections never arrived.
private let connectPollLimit = 500

/// Waits until `count` clients are connected to `hub`, and reports whether they
/// registered within the budget. On timeout the readiness expectation is recorded
/// at the caller's site; the caller must then tear down with `finishAll()` and send
/// no update, so the awaited response bodies end and the test fails readably
/// instead of hanging.
private func waitForClients(
    _ hub: LiveHub,
    count: Int,
    sourceLocation: SourceLocation = #_sourceLocation
) async -> Bool {
    var polls = 0
    while await hub.clientCount < count, polls < connectPollLimit {
        try? await Task.sleep(for: connectPollInterval)
        polls += 1
    }
    let connected = await hub.clientCount
    #expect(
        connected >= count,
        "only \(connected) of \(count) live clients connected within the readiness budget",
        sourceLocation: sourceLocation
    )
    return connected >= count
}

/// Sends one update once a client is connected to `hub`, then closes every connection.
private func sendOnceConnected(_ hub: LiveHub) -> Task<Void, Never> {
    Task {
        guard await waitForClients(hub, count: 1) else {
            // Teardown only: end the streams so the awaited bodies finish; no update is sent.
            await hub.finishAll()
            return
        }
        await hub.send(.greeting) { P("Hi") }
        await hub.finishAll()
    }
}

private func routes(
    _ app: Application,
    liveHub: LiveHub,
    liveScope: @escaping @Sendable (Request) async throws -> String? = { _ in nil },
    guarded: [any ServerAction] = []
) {
    app.serveNebulaScripts()
    app.serveLive(liveHub, scope: liveScope)
    app.serveActions(actions)
    app.serveActions(actions, at: "/open", requiresHTMXHeader: false)
    if !guarded.isEmpty {
        app.serveActions(guarded, at: "/guarded")
    }
    app.post("form") { request in
        let validation = FormValidation(try await request.formValues(), fields: [NameForm.name])
        guard validation.isValid else {
            #if Vapor5 && canImport(NIOHTTPServer)
            return HTMLResponse(status: .unprocessableContent) { TextField(NameForm.name, validation) }
            #else
            return HTMLResponse(status: .unprocessableEntity) { TextField(NameForm.name, validation) }
            #endif
        }
        return HTMLResponse { P("Hello, \(validation.value(for: NameForm.name) ?? "")") }
    }
    app.get("page") { _ in
        GreetingPage(name: "<Ada>")
    }
    app.get { _ in
        HTMLResponse { P("Hello") }
    }
    app.get("fragment") { request in
        if request.htmx.isRequest {
            return HTMLResponse(htmx: HXResponse().trigger("loaded")) { Li("Partial") }
        }
        return HTMLResponse(status: .ok) { Ul { Li("Full") } }
    }
}

#if Vapor5 && canImport(NIOHTTPServer)

/// Runs `test` with an app that has the test routes, and a function that sends a GET.
func withRoutes(
    liveHub: LiveHub = LiveHub(heartbeat: nil),
    liveScope: @escaping @Sendable (Request) async throws -> String? = { _ in nil },
    guarded: [any ServerAction] = [],
    _ test: (_ get: TestClient) async throws -> Void
) async throws {
    try await withApp(configure: { routes($0, liveHub: liveHub, liveScope: liveScope, guarded: guarded) }) { app in
        try await app.testing { client in
            try await test(
                TestClient { method, path, headers, body in
                    var fields = HTTPFields()
                    for (name, value) in headers {
                        fields[HTTPField.Name(name)!] = value
                    }
                    let response: ClientResponse
                    if method == "POST" {
                        response = try await client.post(URI(path: path), headers: fields) { request in
                            request.body = .init(string: body ?? "")
                        }
                    } else {
                        response = try await client.get(URI(path: path), headers: fields)
                    }
                    // A 204 or an empty body is valid (count 0); requireString() would throw
                    // Abort.422 on it. A stream (SSE) still needs collecting.
                    let text = response.body.count == 0 ? "" : try await response.body.requireString()
                    return TestResponse(status: UInt(response.status.code), body: text) { name in
                        HTTPField.Name(name).flatMap { response.headers[$0] }
                    }
                }
            )
        }
    }
}

#else

/// Runs `test` with an app that has the test routes, and a function that sends a GET.
func withRoutes(
    liveHub: LiveHub = LiveHub(heartbeat: nil),
    liveScope: @escaping @Sendable (Request) async throws -> String? = { _ in nil },
    guarded: [any ServerAction] = [],
    _ test: (_ get: TestClient) async throws -> Void
) async throws {
    let app = try await Application.make(.testing)
    routes(app, liveHub: liveHub, liveScope: liveScope, guarded: guarded)
    do {
        try await test(
            TestClient { method, path, headers, body in
                var result: TestResponse?
                try await app.testing().test(
                    HTTPMethod(rawValue: method),
                    path,
                    headers: HTTPHeaders(Array(headers)),
                    body: body.map { ByteBuffer(string: $0) }
                ) { response in
                    let headers = response.headers
                    result = TestResponse(status: response.status.code, body: response.body.string) {
                        headers.first(name: $0)
                    }
                }
                return result!
            }
        )
    } catch {
        try await app.asyncShutdown()
        throw error
    }
    try await app.asyncShutdown()
}

#endif

@Suite struct NebulaVaporTests {
    @Test func rendersHTML() async throws {
        try await withRoutes { get in
            let response = try await get("/", [:])
            #expect(response.status == 200)
            #expect(response.header("Content-Type") == "text/html; charset=utf-8")
            #expect(response.body == "<p>Hello</p>")
        }
    }

    @Test func sendsPages() async throws {
        try await withRoutes { get in
            let response = try await get("/page", [:])
            #expect(response.status == 200)
            #expect(response.header("Content-Type") == "text/html; charset=utf-8")
            #expect(response.body == "<h1>Hello, &lt;Ada&gt;</h1>")
        }
    }

    @Test func readsAndWritesHTMXHeaders() async throws {
        try await withRoutes { get in
            let partial = try await get("/fragment", ["HX-Request": "true"])
            #expect(partial.body == "<li>Partial</li>")
            #expect(partial.header("HX-Trigger") == "loaded")

            let full = try await get("/fragment", [:])
            #expect(full.body == "<ul><li>Full</li></ul>")
        }
    }

    @Test func streamsLiveUpdates() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        let sender = sendOnceConnected(liveHub)
        try await withRoutes(liveHub: liveHub) { get in
            let response = try await get("/_nebula/live", [:])
            #expect(response.status == 200)
            #expect(response.header("Content-Type") == "text/event-stream")
            #expect(response.body == ": connected\n\nevent: greeting\ndata: <p>Hi</p>\n\n")
        }
        await sender.value
    }

    @Test func scopedLiveUpdatesReachOnlyTheirScope() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        let sender = Task {
            guard await waitForClients(liveHub, count: 3) else {
                // Teardown only: end the streams so the awaited bodies finish; no update is sent.
                await liveHub.finishAll()
                return
            }
            await liveHub.send(.greeting, to: "ada") { P("Ada") }
            await liveHub.send(.greeting) { P("Public") }
            await liveHub.finishAll()
        }
        try await withRoutes(liveHub: liveHub, liveScope: scopeFromHeader) { get in
            async let ada = get("/_nebula/live", ["X-Scope": "ada"])
            async let bob = get("/_nebula/live", ["X-Scope": "bob"])
            async let publicClient = get("/_nebula/live", [:])
            let (adaResponse, bobResponse, publicResponse) = try await (ada, bob, publicClient)
            #expect(adaResponse.body == ": connected\n\nevent: greeting\ndata: <p>Ada</p>\n\n")
            // Another scope receives neither the scoped nor the unscoped send.
            #expect(bobResponse.body == ": connected\n\n")
            #expect(publicResponse.body == ": connected\n\nevent: greeting\ndata: <p>Public</p>\n\n")
        }
        await sender.value
    }

    @Test func throwingScopeRefusesTheLiveConnection() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        try await withRoutes(liveHub: liveHub, liveScope: { _ in throw ScopeError() }) { get in
            let response = try await get("/_nebula/live", [:])
            #expect(response.status == 500)
            #expect(response.header("Content-Type") != "text/event-stream")
        }
        #expect(await liveHub.clientCount == 0)
    }

    @Test func throwingAbortScopeKeepsItsStatus() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        try await withRoutes(liveHub: liveHub, liveScope: { _ in throw Abort(.serviceUnavailable) }) { get in
            let response = try await get("/_nebula/live", [:])
            // A framework HTTP error keeps its own status; only other errors answer 500.
            #expect(response.status == 503)
            #expect(response.header("Content-Type") != "text/event-stream")
        }
        #expect(await liveHub.clientCount == 0)
    }

    @Test func readsAndValidatesForms() async throws {
        try await withRoutes { get in
            let valid = try await get.post("/form", form: "name=%20Ada%20")
            #expect(valid.status == 200)
            #expect(valid.body == "<p>Hello, Ada</p>")

            let invalid = try await get.post("/form", form: "name=")
            #expect(invalid.status == 422)
            #expect(invalid.body.contains("This field is required."))
        }
    }

    @Test func runsServerActions() async throws {
        try await withRoutes { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            func post(_ path: String, _ body: String?) async throws -> TestResponse {
                try await get.send("POST", path, htmx, body)
            }

            let added = try await post("/_nebula/actions/count.add", "value=5")
            #expect(added.status == 204)
            #expect(added.body.isEmpty)
            #expect(await actionCounter.total == 5)

            let greeted = try await post("/_nebula/actions/greet", "name=%3CAda%3E")
            #expect(greeted.status == 200)
            #expect(greeted.body == "<p>Hi, &lt;Ada&gt;</p>")
            #expect(greeted.header("HX-Trigger") == "greeted")
            #expect(greeted.header("Content-Type")?.hasPrefix("text/html") == true)

            // The action reads Vapor's request.
            #expect(try await post("/_nebula/actions/whoami", nil).body == "<p>whoami</p>")
            // A click sends no body.
            #expect(try await get.send("POST", "/_nebula/actions/greet", ["HX-Request": "true"], nil).status == 200)
            #expect(try await post("/_nebula/actions/count.add", "value=many").status == 400)
            #expect(try await post("/_nebula/actions/missing", "").status == 404)
        }
    }

    @Test func refusesActionsFromOtherClients() async throws {
        try await withRoutes { get in
            // A plain form from another site cannot add HX-Request.
            let refused = try await get.post("/_nebula/actions/count.add", form: "value=1")
            #expect(refused.status == 403)
            let open = try await get.post("/open/count.add", form: "value=0")
            #expect(open.status == 204)
        }
    }

    @Test func authorizeDeniesActionsWith403AndNoEffects() async throws {
        let counter = ActionCounter()
        let guarded: [any ServerAction] = [
            Action(
                "denied",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
                authorize: { _ in false }
            ),
            Action(
                "throwing",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
                authorize: { _ in throw AuthError() }
            ),
        ]
        try await withRoutes(guarded: guarded) { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            let denied = try await get.send("POST", "/guarded/denied", htmx, "value=5")
            #expect(denied.status == 403)
            // authorize runs before the input converts: a bad value is still 403, not 400.
            #expect(try await get.send("POST", "/guarded/denied", htmx, "value=many").status == 403)
            #expect(try await get.send("POST", "/guarded/throwing", htmx, "value=5").status == 403)
            #expect(await counter.total == 0)
        }
    }

    @Test func authorizeAllowsActionsAndReadsTheRequest() async throws {
        let counter = ActionCounter()
        let guarded: [any ServerAction] = [
            Action(
                "open",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
                authorize: { _ in true }
            ),
            Action(
                "byHeader",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
                authorize: { context in header(context.request, "X-Key") == "sesame" }
            ),
        ]
        try await withRoutes(guarded: guarded) { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            let opened = try await get.send("POST", "/guarded/open", htmx, "value=5")
            #expect(opened.status == 204)
            var withKey = htmx
            withKey["X-Key"] = "sesame"
            #expect(try await get.send("POST", "/guarded/byHeader", withKey, "value=2").status == 204)
            #expect(await counter.total == 7)
            #expect(try await get.send("POST", "/guarded/byHeader", htmx, "value=3").status == 403)
            #expect(await counter.total == 7)
        }
    }

    @Test func hxRequestGateRunsBeforeAuthorize() async throws {
        let counter = ActionCounter()
        let checks = ActionCounter()
        let guarded: [any ServerAction] = [
            Action(
                "counted",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
                authorize: { _ in
                    await checks.add(1)
                    return true
                }
            )
        ]
        try await withRoutes(guarded: guarded) { get in
            // A plain form from another site is refused before authorize runs.
            let refused = try await get.post("/guarded/counted", form: "value=5")
            #expect(refused.status == 403)
            #expect(await checks.total == 0)
            #expect(await counter.total == 0)
        }
    }

    @Test func servesScripts() async throws {
        try await withRoutes { get in
            let htmx = try await get("/_nebula/\(HTMXScript.fileName)", [:])
            #expect(htmx.status == 200)
            #expect(htmx.header("Content-Type") == "text/javascript; charset=utf-8")
            #expect(htmx.header("Cache-Control")?.contains("immutable") == true)
            #expect(htmx.body.hasPrefix("var htmx"))

            #expect(try await get("/_nebula/\(AlpineScript.fileName)", [:]).status == 200)
            let runtime = try await get("/_nebula/\(NebulaRuntimeScript.fileName)", [:])
            #expect(runtime.status == 200)
            #expect(runtime.body.contains("data-nebula-styles"))
            #expect(try await get("/_nebula/nope.js", [:]).status == 404)
        }
    }
}
