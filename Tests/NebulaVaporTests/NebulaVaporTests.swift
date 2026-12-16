import HTTPTypes
import NebulaVapor
import Testing
import Vapor
import VaporTesting

/// What the tests check in a response, the same for Vapor 4 and Vapor 5.
private struct TestResponse {
    var status: UInt
    var body: String
    var header: (String) -> String?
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

private func routes(_ app: Application, liveHub: LiveHub) {
    app.serveNebulaScripts()
    app.serveLive(liveHub)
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
private func withRoutes(
    liveHub: LiveHub = LiveHub(heartbeat: nil),
    _ test: (_ get: (String, [String: String]) async throws -> TestResponse) async throws -> Void
) async throws {
    try await withApp(configure: { routes($0, liveHub: liveHub) }) { app in
        try await app.testing { client in
            try await test { path, headers in
                var fields = HTTPFields()
                for (name, value) in headers {
                    fields[HTTPField.Name(name)!] = value
                }
                let response = try await client.get(URI(path: path), headers: fields)
                let body = try await response.body.requireString()
                return TestResponse(status: UInt(response.status.code), body: body) { name in
                    HTTPField.Name(name).flatMap { response.headers[$0] }
                }
            }
        }
    }
}

#else

/// Runs `test` with an app that has the test routes, and a function that sends a GET.
private func withRoutes(
    liveHub: LiveHub = LiveHub(heartbeat: nil),
    _ test: (_ get: (String, [String: String]) async throws -> TestResponse) async throws -> Void
) async throws {
    let app = try await Application.make(.testing)
    routes(app, liveHub: liveHub)
    do {
        try await test { path, headers in
            var result: TestResponse?
            try await app.testing().test(.GET, path, headers: HTTPHeaders(Array(headers))) { response in
                let headers = response.headers
                result = TestResponse(status: response.status.code, body: response.body.string) {
                    headers.first(name: $0)
                }
            }
            return result!
        }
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

    @Test func servesScripts() async throws {
        try await withRoutes { get in
            let htmx = try await get("/_nebula/\(HTMXScript.fileName)", [:])
            #expect(htmx.status == 200)
            #expect(htmx.header("Content-Type") == "text/javascript; charset=utf-8")
            #expect(htmx.header("Cache-Control")?.contains("immutable") == true)
            #expect(htmx.body.hasPrefix("var htmx"))

            #expect(try await get("/_nebula/\(AlpineScript.fileName)", [:]).status == 200)
            #expect(try await get("/_nebula/nope.js", [:]).status == 404)
        }
    }
}
