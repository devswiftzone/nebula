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

private enum NameForm {
    static let name = FormField("name", label: "Name", rules: [.required])
}

@Suite struct NebulaHummingbirdTests {
    private func makeApp(liveHub: LiveHub = LiveHub(heartbeat: nil)) -> some ApplicationProtocol {
        let router = Router()
        router.serveNebulaScripts()
        router.serveLive(liveHub)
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

    @Test func servesScripts() async throws {
        try await makeApp().test(.router) { client in
            try await client.execute(uri: "/_nebula/\(HTMXScript.fileName)", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "text/javascript; charset=utf-8")
                #expect(response.headers[.cacheControl]?.contains("immutable") == true)
                #expect(String(buffer: response.body).hasPrefix("var htmx"))
            }
            try await client.execute(uri: "/_nebula/nope.js", method: .get) { response in
                #expect(response.status == .notFound)
            }
        }
    }
}
