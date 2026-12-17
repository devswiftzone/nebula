import HTTPTypes
import Hummingbird
import HummingbirdTesting
import NebulaHummingbird
import Testing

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
        let hasContext = context.requestContext(as: BasicRequestContext.self) != nil
        return .html { P("\(context.request.uri.path) \(hasContext)") }
    },
]

private enum NameForm {
    static let name = FormField("name", label: "Name", rules: [.required])
}

@Suite struct NebulaHummingbirdTests {
    private func makeApp(
        liveHub: LiveHub = LiveHub(heartbeat: nil),
        liveScope: @escaping @Sendable (Request, BasicRequestContext) async throws -> String? = { _, _ in nil },
        guarded: [any ServerAction] = []
    ) -> some ApplicationProtocol {
        let router = Router()
        router.serveNebulaScripts()
        router.serveLive(liveHub, scope: liveScope)
        router.serveActions(actions)
        router.serveActions(actions, at: "/open", requiresHTMXHeader: false)
        if !guarded.isEmpty {
            router.serveActions(guarded, at: "/guarded")
        }
        router.get("/") { _, _ in
            HTMLResponse { P("Hello") }
        }
        router.get("/page") { _, _ in
            GreetingPage(name: "<Ada>")
        }
        router.post("/form") { request, _ in
            let validation = FormValidation(try await request.formValues(), fields: [NameForm.name])
            guard validation.isValid else {
                return HTMLResponse(status: .unprocessableContent) { TextField(NameForm.name, validation) }
            }
            return HTMLResponse { P("Hello, \(validation.value(for: NameForm.name) ?? "")") }
        }
        router.get("/fragment") { request, _ in
            if request.htmx.isRequest {
                return HTMLResponse(htmx: HXResponse().trigger("loaded")) { Li("Partial") }
            }
            return HTMLResponse { Ul { Li("Full") } }
        }
        return Application(router: router)
    }

    @Test func rendersHTML() async throws {
        try await makeApp().test(.router) { client in
            try await client.execute(uri: "/", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "text/html; charset=utf-8")
                #expect(String(buffer: response.body) == "<p>Hello</p>")
            }
        }
    }

    @Test func sendsPages() async throws {
        try await makeApp().test(.router) { client in
            try await client.execute(uri: "/page", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "text/html; charset=utf-8")
                #expect(String(buffer: response.body) == "<h1>Hello, &lt;Ada&gt;</h1>")
            }
        }
    }

    @Test func readsAndWritesHTMXHeaders() async throws {
        try await makeApp().test(.router) { client in
            let hxRequest = HTTPField.Name("HX-Request")!
            try await client.execute(uri: "/fragment", method: .get, headers: [hxRequest: "true"]) { response in
                #expect(String(buffer: response.body) == "<li>Partial</li>")
                #expect(response.headers[HTTPField.Name("HX-Trigger")!] == "loaded")
            }
            try await client.execute(uri: "/fragment", method: .get) { response in
                #expect(String(buffer: response.body) == "<ul><li>Full</li></ul>")
            }
        }
    }

    @Test func streamsLiveUpdates() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        let sender = sendOnceConnected(liveHub)
        try await makeApp(liveHub: liveHub).test(.router) { client in
            try await client.execute(uri: "/_nebula/live", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "text/event-stream")
                #expect(String(buffer: response.body) == ": connected\n\nevent: greeting\ndata: <p>Hi</p>\n\n")
            }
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
        let scopeHeader = HTTPField.Name("X-Scope")!
        let app = makeApp(liveHub: liveHub, liveScope: { request, _ in request.headers[scopeHeader] })
        try await app.test(.router) { client in
            async let ada = client.execute(uri: "/_nebula/live", method: .get, headers: [scopeHeader: "ada"])
            async let bob = client.execute(uri: "/_nebula/live", method: .get, headers: [scopeHeader: "bob"])
            async let publicClient = client.execute(uri: "/_nebula/live", method: .get)
            let (adaResponse, bobResponse, publicResponse) = try await (ada, bob, publicClient)
            #expect(String(buffer: adaResponse.body) == ": connected\n\nevent: greeting\ndata: <p>Ada</p>\n\n")
            // Another scope receives neither the scoped nor the unscoped send.
            #expect(String(buffer: bobResponse.body) == ": connected\n\n")
            #expect(String(buffer: publicResponse.body) == ": connected\n\nevent: greeting\ndata: <p>Public</p>\n\n")
        }
        await sender.value
    }

    @Test func throwingScopeRefusesTheLiveConnection() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        let app = makeApp(liveHub: liveHub, liveScope: { _, _ in throw ScopeError() })
        try await app.test(.router) { client in
            let response = try await client.execute(uri: "/_nebula/live", method: .get)
            #expect(response.status == .internalServerError)
            #expect(response.headers[.contentType] != "text/event-stream")
        }
        #expect(await liveHub.clientCount == 0)
    }

    @Test func throwingHTTPErrorScopeKeepsItsStatus() async throws {
        let liveHub = LiveHub(heartbeat: nil)
        let app = makeApp(liveHub: liveHub, liveScope: { _, _ in throw HTTPError(.serviceUnavailable) })
        try await app.test(.router) { client in
            let response = try await client.execute(uri: "/_nebula/live", method: .get)
            // A framework HTTP error keeps its own status; only other errors answer 500.
            #expect(response.status == .serviceUnavailable)
            #expect(response.headers[.contentType] != "text/event-stream")
        }
        #expect(await liveHub.clientCount == 0)
    }

    @Test func readsAndValidatesForms() async throws {
        try await makeApp().test(.router) { client in
            let form: HTTPFields = [.contentType: "application/x-www-form-urlencoded"]
            try await client.execute(
                uri: "/form",
                method: .post,
                headers: form,
                body: ByteBuffer(string: "name=%20Ada%20")
            ) { response in
                #expect(response.status == .ok)
                #expect(String(buffer: response.body) == "<p>Hello, Ada</p>")
            }
            try await client.execute(uri: "/form", method: .post, headers: form, body: ByteBuffer(string: "name=")) {
                response in
                #expect(response.status.code == 422)
                #expect(String(buffer: response.body).contains("This field is required."))
            }
        }
    }

    @Test func runsServerActions() async throws {
        try await makeApp().test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded", HTTPField.Name("HX-Request")!: "true",
            ]
            func post(_ path: String, _ body: String) async throws -> TestResponse {
                try await client.execute(uri: path, method: .post, headers: form, body: ByteBuffer(string: body))
            }

            let added = try await post("/_nebula/actions/count.add", "value=5")
            #expect(added.status == .noContent)
            #expect(added.body.readableBytes == 0)
            #expect(await actionCounter.total == 5)

            let greeted = try await post("/_nebula/actions/greet", "name=%3CAda%3E")
            #expect(greeted.status == .ok)
            #expect(String(buffer: greeted.body) == "<p>Hi, &lt;Ada&gt;</p>")
            #expect(greeted.headers[HTTPField.Name("HX-Trigger")!] == "greeted")
            #expect(greeted.headers[.contentType]?.hasPrefix("text/html") == true)

            // The action reads Hummingbird's request and request context.
            #expect(
                String(buffer: try await post("/_nebula/actions/whoami", "").body)
                    == "<p>/_nebula/actions/whoami true</p>")
            // A click sends no body.
            let click: HTTPFields = [HTTPField.Name("HX-Request")!: "true"]
            #expect(
                try await client.execute(uri: "/_nebula/actions/greet", method: .post, headers: click).status == .ok)
            #expect(try await post("/_nebula/actions/count.add", "value=many").status == .badRequest)
            #expect(try await post("/_nebula/actions/missing", "").status == .notFound)
        }
    }

    @Test func refusesActionsFromOtherClients() async throws {
        try await makeApp().test(.router) { client in
            // A plain form from another site cannot add HX-Request.
            let form: HTTPFields = [.contentType: "application/x-www-form-urlencoded"]
            let refused = try await client.execute(
                uri: "/_nebula/actions/count.add", method: .post, headers: form, body: ByteBuffer(string: "value=1"))
            #expect(refused.status == .forbidden)
            let open = try await client.execute(
                uri: "/open/count.add", method: .post, headers: form, body: ByteBuffer(string: "value=0"))
            #expect(open.status == .noContent)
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
        try await makeApp(guarded: guarded).test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded", HTTPField.Name("HX-Request")!: "true",
            ]
            func post(_ path: String, _ body: String) async throws -> TestResponse {
                try await client.execute(uri: path, method: .post, headers: form, body: ByteBuffer(string: body))
            }
            let denied = try await post("/guarded/denied", "value=5")
            #expect(denied.status == .forbidden)
            // authorize runs before the input converts: a bad value is still 403, not 400.
            #expect(try await post("/guarded/denied", "value=many").status == .forbidden)
            #expect(try await post("/guarded/throwing", "value=5").status == .forbidden)
            #expect(await counter.total == 0)
        }
    }

    @Test func authorizeAllowsActionsAndReadsTheRequest() async throws {
        let counter = ActionCounter()
        let keyHeader = HTTPField.Name("X-Key")!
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
                authorize: { context in
                    context.requestContext(as: BasicRequestContext.self) != nil
                        && context.request.headers[keyHeader] == "sesame"
                }
            ),
        ]
        try await makeApp(guarded: guarded).test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded", HTTPField.Name("HX-Request")!: "true",
            ]
            func post(_ path: String, _ body: String, headers: HTTPFields = form) async throws -> TestResponse {
                try await client.execute(uri: path, method: .post, headers: headers, body: ByteBuffer(string: body))
            }
            let opened = try await post("/guarded/open", "value=5")
            #expect(opened.status == .noContent)
            var withKey = form
            withKey[keyHeader] = "sesame"
            #expect(try await post("/guarded/byHeader", "value=2", headers: withKey).status == .noContent)
            #expect(await counter.total == 7)
            #expect(try await post("/guarded/byHeader", "value=3").status == .forbidden)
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
        try await makeApp(guarded: guarded).test(.router) { client in
            // A plain form from another site is refused before authorize runs.
            let form: HTTPFields = [.contentType: "application/x-www-form-urlencoded"]
            let refused = try await client.execute(
                uri: "/guarded/counted", method: .post, headers: form, body: ByteBuffer(string: "value=5"))
            #expect(refused.status == .forbidden)
            #expect(await checks.total == 0)
            #expect(await counter.total == 0)
        }
    }

    @Test func servesScripts() async throws {
        try await makeApp().test(.router) { client in
            try await client.execute(uri: "/_nebula/\(HTMXScript.fileName)", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "text/javascript; charset=utf-8")
                #expect(response.headers[.cacheControl]?.contains("immutable") == true)
                #expect(String(buffer: response.body).hasPrefix("var htmx"))
            }
            try await client.execute(uri: "/_nebula/\(NebulaRuntimeScript.fileName)", method: .get) { response in
                #expect(response.status == .ok)
                #expect(String(buffer: response.body).contains("data-nebula-styles"))
            }
            try await client.execute(uri: "/_nebula/nope.js", method: .get) { response in
                #expect(response.status == .notFound)
            }
        }
    }
}
