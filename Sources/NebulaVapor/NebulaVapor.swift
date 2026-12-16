// NebulaVapor builds against Vapor 4 by default, and against Vapor 5 when the
// package's `Vapor5` trait is on. Both share this public API:
// `HTMLResponse`, `request.htmx` and `serveNebulaScripts(at:)`.
//
// The Vapor 5 code also needs NIOHTTPServer, which Vapor 5 always depends on and
// Vapor 4 never does. Tools that turn every trait on, such as the DocC plugin,
// then still build the Vapor 4 code while Vapor 4 is the resolved version.

import HTTPTypes
@_exported import Nebula
import NebulaAssets
import Vapor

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
}

func scriptResponse(_ asset: NebulaAssets.Asset) -> Response {
    var headers = HTTPHeaders()
    headers.replaceOrAdd(name: .contentType, value: asset.contentType)
    headers.replaceOrAdd(name: .cacheControl, value: NebulaAssets.cacheControl)
    return Response(status: .ok, headers: headers, body: .init(buffer: ByteBuffer(bytes: asset.bytes)))
}

#endif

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
