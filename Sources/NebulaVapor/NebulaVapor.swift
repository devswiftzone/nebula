// NebulaVapor builds against Vapor 4 by default, and against Vapor 5 when the
// package's `Vapor5` trait is on. Both share this public API:
// `HTMLResponse`, `HTMLPage`, `request.htmx`, `serveNebulaScripts(at:)` and `serveLive(_:at:)`.
//
// The Vapor 5 code also needs NIOHTTPServer, which Vapor 5 always depends on and
// Vapor 4 never does. Tools that turn every trait on, such as the DocC plugin,
// then still build the Vapor 4 code while Vapor 4 is the resolved version.

import HTTPTypes
@_exported import Nebula
import NebulaAssets
import Vapor

// Vapor 5 without the trait would otherwise fail with errors about missing
// Vapor 4 types, which do not say what to change.
#if !Vapor5 && canImport(NIOHTTPServer)
#error(
    "NebulaVapor found Vapor 5, but the Vapor5 trait is off. Add traits: [\"Vapor5\"] to the nebula package in your Package.swift."
)
#endif

#if Vapor5 && canImport(NIOHTTPServer)
import Foundation

/// The status type of a Vapor response.
public typealias HTMLResponseStatus = HTTPResponse.Status
#else
/// The status type of a Vapor response.
public typealias HTMLResponseStatus = HTTPResponseStatus
#endif

/// A response that sends rendered HTML, with optional htmx headers.
///
/// ```swift
/// app.get { req in
///     HTMLResponse {
///         HomePage()
///     }
/// }
/// ```
public struct HTMLResponse: Sendable {
    /// The response's status.
    public var status: HTMLResponseStatus
    /// The htmx headers to send with the response.
    public var htmx: HXResponse
    /// The rendered HTML, as UTF-8 bytes.
    public let bytes: [UInt8]

    /// Renders the HTML the builder gives.
    public init<Content: HTML>(
        status: HTMLResponseStatus = .ok,
        htmx: HXResponse = HXResponse(),
        @HTMLBuilder content: () -> Content
    ) {
        self.init(content(), status: status, htmx: htmx)
    }

    /// Renders `content`.
    public init<Content: HTML>(
        _ content: Content,
        status: HTMLResponseStatus = .ok,
        htmx: HXResponse = HXResponse()
    ) {
        var bytes: [UInt8] = []
        content.render(into: &bytes)
        self.status = status
        self.htmx = htmx
        self.bytes = bytes
    }
}

#if Vapor5 && canImport(NIOHTTPServer)
/// A page that a route can return as it is, without wrapping it in ``HTMLResponse``.
///
/// ```swift
/// struct HomePage: HTMLPage {
///     var body: some HTML {
///         Document(title: "Home") { NebulaScripts() } body: { H1("Hello") }
///     }
/// }
///
/// app.get { _ in HomePage() }
/// ```
///
/// It is sent with status 200 and no htmx headers. To set either, return an
/// ``HTMLResponse`` instead: `HTMLResponse(HomePage(), status: .created)`.
public protocol HTMLPage: HTML, ResponseEncodable {}
#else
/// A page that a route can return as it is, without wrapping it in ``HTMLResponse``.
///
/// ```swift
/// struct HomePage: HTMLPage {
///     var body: some HTML {
///         Document(title: "Home") { NebulaScripts() } body: { H1("Hello") }
///     }
/// }
///
/// app.get { _ in HomePage() }
/// ```
///
/// It is sent with status 200 and no htmx headers. To set either, return an
/// ``HTMLResponse`` instead: `HTMLResponse(HomePage(), status: .created)`.
public protocol HTMLPage: HTML, AsyncResponseEncodable {}
#endif

extension HTMLPage {
    /// Renders the page into an ``HTMLResponse``.
    public func encodeResponse(for request: Request) async throws -> Response {
        try await HTMLResponse(self).encodeResponse(for: request)
    }
}

#if Vapor5 && canImport(NIOHTTPServer)

extension HTMLResponse: ResponseEncodable {
    public func encodeResponse(for request: Request) async throws -> Response {
        var headers = HTTPFields()
        headers.contentType = .html
        for header in htmx.headers {
            if let name = HTTPField.Name(header.name) {
                headers[name] = header.value
            }
        }
        return Response(status: status, headers: headers, body: .init(data: Data(bytes)))
    }
}

extension Request {
    /// The htmx headers of this request.
    public var htmx: HXRequest {
        HXRequest { name in HTTPField.Name(name).flatMap { self.headers[$0] } }
    }

    /// The submitted form, for ``FormValidation``.
    ///
    /// It reads URL-encoded forms, which htmx and browsers send, and flat JSON objects.
    public func formValues() async throws -> FormValues {
        FormValues(try await content.decode([String: String].self))
    }
}

func scriptResponse(_ asset: NebulaAssets.Asset) -> Response {
    Response(
        status: .ok,
        headers: [
            .contentType: asset.contentType,
            .cacheControl: NebulaAssets.cacheControl,
        ],
        body: .init(data: Data(asset.bytes))
    )
}

func liveResponse(_ stream: AsyncStream<[UInt8]>) -> Response {
    Response(
        status: .ok,
        headers: [
            .contentType: "text/event-stream",
            .cacheControl: "no-cache",
            HTTPField.Name("X-Accel-Buffering")!: "no",
        ],
        body: .init(stream: { writer in
            for await chunk in stream {
                try await writer.write(chunk)
            }
        })
    )
}

/// Ends the live connections when the app shuts down, so it does not wait for them.
struct LiveShutdown: LifecycleHandler {
    let hub: LiveHub

    func shutdown(_ application: Application) async {
        await hub.finishAll()
    }
}

extension Application {
    func finishLiveOnShutdown(_ hub: LiveHub) {
        addLifecycleHandler(LiveShutdown(hub: hub))
    }
}

#else

extension HTMLResponse: AsyncResponseEncodable {
    public func encodeResponse(for request: Request) async throws -> Response {
        var headers = HTTPHeaders()
        headers.contentType = .html
        for header in htmx.headers {
            headers.replaceOrAdd(name: header.name, value: header.value)
        }
        return Response(status: status, headers: headers, body: .init(buffer: ByteBuffer(bytes: bytes)))
    }
}

extension Request {
    /// The htmx headers of this request.
    public var htmx: HXRequest {
        HXRequest { self.headers.first(name: $0) }
    }

    /// The submitted form, for ``FormValidation``.
    ///
    /// It reads URL-encoded forms, which htmx and browsers send, and flat JSON objects.
    public func formValues() async throws -> FormValues {
        FormValues(try content.decode([String: String].self))
    }
}

func scriptResponse(_ asset: NebulaAssets.Asset) -> Response {
    var headers = HTTPHeaders()
    headers.replaceOrAdd(name: .contentType, value: asset.contentType)
    headers.replaceOrAdd(name: .cacheControl, value: NebulaAssets.cacheControl)
    return Response(status: .ok, headers: headers, body: .init(buffer: ByteBuffer(bytes: asset.bytes)))
}

func liveResponse(_ stream: AsyncStream<[UInt8]>) -> Response {
    var headers = HTTPHeaders()
    headers.replaceOrAdd(name: .contentType, value: "text/event-stream")
    headers.replaceOrAdd(name: .cacheControl, value: "no-cache")
    headers.replaceOrAdd(name: "X-Accel-Buffering", value: "no")
    return Response(
        status: .ok,
        headers: headers,
        body: .init(managedAsyncStream: { writer in
            for await chunk in stream {
                try await writer.writeBuffer(ByteBuffer(bytes: chunk))
            }
        })
    )
}

/// Ends the live connections when the app shuts down, so it does not wait for them.
struct LiveShutdown: LifecycleHandler {
    let hub: LiveHub

    func shutdownAsync(_ application: Application) async {
        await hub.finishAll()
    }
}

extension Application {
    func finishLiveOnShutdown(_ hub: LiveHub) {
        lifecycle.use(LiveShutdown(hub: hub))
    }
}

#endif

extension Application {
    /// Serves live updates from `hub` at `path`, where ``Live`` regions inside an
    /// element with `.live()` connect.
    ///
    /// Call it once when you configure your app, then send updates from any route:
    ///
    /// ```swift
    /// app.serveLive()
    ///
    /// app.post("counter", "increment") { _ in
    ///     let count = await counter.increment()
    ///     await LiveHub.shared.send(.counter) { Counter(count: count) }
    ///     return HTMLResponse { Counter(count: count) }
    /// }
    /// ```
    ///
    /// The connections are closed when the app shuts down.
    public func serveLive(_ hub: LiveHub = .shared, at path: String = LiveHub.defaultPath) {
        finishLiveOnShutdown(hub)
        // The element type is inferred, as Vapor 5 does not re-export `PathComponent`.
        let group = grouped(path.split(separator: "/").map { .init(stringLiteral: String($0)) })
        group.get { _ -> Response in
            liveResponse(await hub.connect())
        }
    }
}

extension RoutesBuilder {
    /// Serves the htmx and Alpine.js scripts Nebula embeds, at the path that
    /// ``HTMXScript`` and ``AlpineScript`` link to.
    ///
    /// Call it once when you configure your app: `app.serveNebulaScripts()`.
    public func serveNebulaScripts(at basePath: String = NebulaScripts.defaultBasePath) {
        // The element type is inferred, as Vapor 5 does not re-export `PathComponent`.
        let group = grouped(basePath.split(separator: "/").map { .init(stringLiteral: String($0)) })
        group.get(":file") { request -> Response in
            guard let fileName = request.parameters.get("file"),
                let asset = NebulaAssets.asset(named: fileName)
            else {
                throw Abort(.notFound)
            }
            return scriptResponse(asset)
        }
    }
}
