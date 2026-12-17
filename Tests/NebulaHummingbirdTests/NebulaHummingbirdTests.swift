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

/// Sends one update once a client is connected to `hub`, then closes every connection.
private func sendOnceConnected(_ hub: LiveHub) -> Task<Void, Never> {
    Task {
        var attempts = 0
        while await hub.clientCount == 0, attempts < 500 {
            try? await Task.sleep(for: .milliseconds(10))
            attempts += 1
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
        liveScope: @escaping @Sendable (Request, BasicRequestContext) async throws -> String? = { _, _ in nil }
    ) -> some ApplicationProtocol {
        let router = Router()
        router.serveNebulaScripts()
        router.serveLive(liveHub, scope: liveScope)
        router.serveActions(actions)
        router.serveActions(actions, at: "/open", requiresHTMXHeader: false)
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
            var attempts = 0
            while await liveHub.clientCount < 3, attempts < 500 {
                try? await Task.sleep(for: .milliseconds(10))
                attempts += 1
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
