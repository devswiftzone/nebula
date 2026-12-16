import HTTPTypes
import Hummingbird
@_exported import Nebula
import NebulaAssets
import ServiceLifecycle

/// A response that sends rendered HTML, with optional htmx headers.
///
/// ```swift
/// router.get("/") { request, context in
///     HTMLResponse {
///         HomePage()
///     }
/// }
/// ```
public struct HTMLResponse: ResponseGenerator, Sendable {
    /// The response's status.
    public var status: HTTPResponse.Status
    /// The htmx headers to send with the response.
    public var htmx: HXResponse
    /// The rendered HTML, as UTF-8 bytes.
    public let bytes: [UInt8]

    /// Renders the HTML the builder gives.
    public init<Content: HTML>(
        status: HTTPResponse.Status = .ok,
        htmx: HXResponse = HXResponse(),
        @HTMLBuilder content: () -> Content
    ) {
        self.init(content(), status: status, htmx: htmx)
    }

    /// Renders `content`.
    public init<Content: HTML>(
        _ content: Content,
        status: HTTPResponse.Status = .ok,
        htmx: HXResponse = HXResponse()
    ) {
        var bytes: [UInt8] = []
        content.render(into: &bytes)
        self.status = status
        self.htmx = htmx
        self.bytes = bytes
    }

    public func response(from request: Request, context: some RequestContext) throws -> Response {
        var headers: HTTPFields = [.contentType: "text/html; charset=utf-8"]
        for header in htmx.headers {
            if let name = HTTPField.Name(header.name) {
                headers[name] = header.value
            }
        }
        return Response(
            status: status,
            headers: headers,
            body: ResponseBody(byteBuffer: ByteBuffer(bytes: bytes))
        )
    }
}

/// A page that a route can return as it is, without wrapping it in ``HTMLResponse``.
///
/// ```swift
/// struct HomePage: HTMLPage {
///     var body: some HTML {
///         Document(title: "Home") { NebulaScripts() } body: { H1("Hello") }
///     }
/// }
///
/// router.get("/") { _, _ in HomePage() }
/// ```
///
/// It is sent with status 200 and no htmx headers. To set either, return an
/// ``HTMLResponse`` instead: `HTMLResponse(HomePage(), status: .created)`.
public protocol HTMLPage: HTML, ResponseGenerator {}

extension HTMLPage {
    /// Renders the page into an ``HTMLResponse``.
    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try HTMLResponse(self).response(from: request, context: context)
    }
}

extension Request {
    /// The htmx headers of this request.
    public var htmx: HXRequest {
        HXRequest { name in HTTPField.Name(name).flatMap { headers[$0] } }
    }

    /// The submitted URL-encoded form, which htmx and browsers send, for ``FormValidation``.
    ///
    /// - Parameter maxSize: The largest body read, in bytes. Larger ones throw.
    public func formValues(maxSize: Int = 1 << 20) async throws -> FormValues {
        let body = try await body.collect(upTo: maxSize)
        return FormValues(try URLEncodedFormDecoder().decode([String: String].self, from: String(buffer: body)))
    }
}

extension RouterMethods {
    /// Serves the htmx and Alpine.js scripts Nebula embeds, at the path that
    /// ``HTMXScript`` and ``AlpineScript`` link to.
    ///
    /// Call it once when you build your router: `router.serveNebulaScripts()`.
    @discardableResult
    public func serveNebulaScripts(at basePath: String = NebulaScripts.defaultBasePath) -> Self {
        let path = basePath.hasSuffix("/") ? basePath + ":file" : basePath + "/:file"
        return get(RouterPath(path)) { _, context -> Response in
            guard let fileName = context.parameters.get("file"),
                let asset = NebulaAssets.asset(named: fileName)
            else {
                throw HTTPError(.notFound)
            }
            return Response(
                status: .ok,
                headers: [
                    .contentType: asset.contentType,
                    .cacheControl: NebulaAssets.cacheControl,
                ],
                body: ResponseBody(byteBuffer: ByteBuffer(bytes: asset.bytes))
            )
        }
    }
}

extension RouterMethods {
    /// Serves live updates from `hub` at `path`, where ``Live`` regions inside an
    /// element with `.live()` connect.
    ///
    /// Call it once when you build your router, then send updates from any route:
    ///
    /// ```swift
    /// router.serveLive()
    ///
    /// router.post("/counter/increment") { _, _ in
    ///     let count = await counter.increment()
    ///     await LiveHub.shared.send(.counter) { Counter(count: count) }
    ///     return HTMLResponse(Counter(count: count))
    /// }
    /// ```
    ///
    /// The connections are closed when the app shuts down gracefully, so shutdown
    /// does not wait for them.
    @discardableResult
    public func serveLive(_ hub: LiveHub = .shared, at path: String = LiveHub.defaultPath) -> Self {
        get(RouterPath(path)) { _, _ -> Response in
            let stream = await hub.connect()
            return Response(
                status: .ok,
                headers: [
                    .contentType: "text/event-stream",
                    .cacheControl: "no-cache",
                    HTTPField.Name("X-Accel-Buffering")!: "no",
                ],
                body: ResponseBody { writer in
                    try await withGracefulShutdownHandler {
                        for await chunk in stream {
                            try await writer.write(ByteBuffer(bytes: chunk))
                        }
                    } onGracefulShutdown: {
                        Task { await hub.finishAll() }
                    }
                    try await writer.finish(nil)
                }
            )
        }
    }
}

extension RouterMethods {
    /// Serves server actions at `path`, where NebulaUI's event modifiers, such as
    /// `.onClick(action)`, post to.
    ///
    /// ```swift
    /// let increment = Action("counter.increment") { _ in
    ///     let count = await counter.increment()
    ///     await LiveHub.shared.send(.counter) { Counter(count: count) }
    /// }
    ///
    /// router.serveActions(increment)
    /// ```
    ///
    /// Each action is served at `path/name`. An unknown name answers 404, and a
    /// value that does not convert to the action's input answers 400.
    @discardableResult
    public func serveActions(_ actions: any ServerAction..., at path: String = ActionRegistry.defaultPath) -> Self {
        serveActions(actions, at: path)
    }

    /// Serves server actions at `path`. See ``serveActions(_:at:)-(ServerAction...,_)``.
    @discardableResult
    public func serveActions(_ actions: [any ServerAction], at path: String = ActionRegistry.defaultPath) -> Self {
        let registry = ActionRegistry(actions)
        let route = path.hasSuffix("/") ? path + ":action" : path + "/:action"
        return post(RouterPath(route)) { request, context -> Response in
            let name = try context.parameters.require("action")
            // An action run by a click sends no body.
            let form = (try? await request.formValues()) ?? FormValues()
            let actionContext = ActionContext(form: form, htmx: request.htmx)
            let result: ActionResult
            do {
                guard let found = try await registry.run(name, context: actionContext) else {
                    throw HTTPError(.notFound)
                }
                result = found
            } catch is ActionError {
                throw HTTPError(.badRequest)
            }
            var headers = HTTPFields()
            for header in result.htmx.headers {
                if let name = HTTPField.Name(header.name) {
                    headers[name] = header.value
                }
            }
            guard let bytes = result.bytes else {
                return Response(status: .init(code: result.status), headers: headers)
            }
            headers[.contentType] = "text/html; charset=utf-8"
            return Response(
                status: .init(code: result.status),
                headers: headers,
                body: ResponseBody(byteBuffer: ByteBuffer(bytes: bytes))
            )
        }
    }
}
