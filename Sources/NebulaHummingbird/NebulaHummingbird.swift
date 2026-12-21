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
    ///
    /// `scope` derives each connection's scope from the request and context, so
    /// one user's updates never reach another. Return the signed-in user's ID, or
    /// `nil` for a public connection:
    ///
    /// ```swift
    /// router.serveLive(scope: { _, context in context.identity?.userID })
    /// ```
    ///
    /// A scoped send reaches only connections of that scope; an unscoped send
    /// reaches only public connections, never scoped ones. If `scope` throws, the
    /// connection is refused: an `HTTPError` keeps its status, any other error
    /// answers 500.
    @discardableResult
    public func serveLive(
        _ hub: LiveHub = .shared,
        at path: String = LiveHub.defaultPath,
        scope: @escaping @Sendable (Request, Context) async throws -> String? = { _, _ in nil }
    ) -> Self {
        get(RouterPath(path)) { request, context -> Response in
            eventStreamResponse(await hub.connect(scope: try await scope(request, context)), hub: hub)
        }
    }

    /// Serves dev reload at `path`, where ``DevReloadScript`` connects, so open
    /// pages refresh when the server restarts. For development only:
    ///
    /// ```swift
    /// if environment.get("APP_ENV") == "development" {
    ///     router.serveDevReload()
    /// }
    /// ```
    ///
    /// The connections are closed when the app shuts down gracefully, so shutdown
    /// does not wait for them.
    @discardableResult
    public func serveDevReload(_ reload: DevReload = .shared, at path: String = DevReload.defaultPath) -> Self {
        get(RouterPath(path)) { _, _ -> Response in
            eventStreamResponse(await reload.connect(), hub: reload.hub)
        }
    }
}

/// A `text/event-stream` response that writes `stream`, and ends every connection
/// of `hub` on graceful shutdown.
private func eventStreamResponse(_ stream: AsyncStream<[UInt8]>, hub: LiveHub) -> Response {
    Response(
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
    ///
    /// Requests without the `HX-Request` header answer 403, so another site cannot
    /// make a browser run an action with a plain form: a cross-site request cannot
    /// add the header without the server's CORS consent. Pass
    /// `requiresHTMXHeader: false` only for clients that are not htmx.
    ///
    /// To let only signed-in users run the actions, serve them in a group with your
    /// authentication middleware, and declare who may run each action with its
    /// `authorize:` check, which reads `context.requestContext(as:)`:
    ///
    /// ```swift
    /// router.group().add(middleware: SessionAuthenticator(users: users)).serveActions(actions)
    /// ```
    ///
    /// After the `HX-Request` check and before the input converts or the action runs,
    /// the action's `authorize:` check runs; `false` or a thrown error answers 403 and
    /// the action does not run. A thrown error's description is logged server-side at
    /// warning level through the request context's logger; a deliberate policy denial
    /// (`false`) is not logged. The response is a bare 403 either way: the cause never
    /// appears in its body or headers.
    @discardableResult
    public func serveActions(
        _ actions: any ServerAction...,
        at path: String = ActionRegistry.defaultPath,
        requiresHTMXHeader: Bool = true
    ) -> Self {
        serveActions(actions, at: path, requiresHTMXHeader: requiresHTMXHeader)
    }

    /// Serves server actions at `path`, as the variadic `serveActions` does.
    @discardableResult
    public func serveActions(
        _ actions: [any ServerAction],
        at path: String = ActionRegistry.defaultPath,
        requiresHTMXHeader: Bool = true
    ) -> Self {
        let registry = ActionRegistry(actions)
        let route = path.hasSuffix("/") ? path + ":action" : path + "/:action"
        return post(RouterPath(route)) { request, context -> Response in
            if requiresHTMXHeader, !request.htmx.isRequest {
                throw HTTPError(.forbidden)
            }
            let name = try context.parameters.require("action")
            // An action run by a click sends no body.
            let form = (try? await request.formValues()) ?? FormValues()
            let actionContext = ActionContext(
                form: form,
                htmx: request.htmx,
                request: HummingbirdActionRequest(request: request, context: context)
            )
            let result: ActionResult
            do {
                guard let found = try await registry.run(name, context: actionContext) else {
                    throw HTTPError(.notFound)
                }
                result = found
            } catch ActionError.forbidden(action: let action, cause: let cause) {
                // A thrown authorize error is a fault the operator must see; a policy
                // denial (cause nil) is normal operation and stays silent.
                if let cause {
                    context.logger.warning("Server action \(action) refused: authorize threw \(cause)")
                }
                throw HTTPError(.forbidden)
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

/// The request and request context an action runs with.
struct HummingbirdActionRequest: Sendable {
    let request: Request
    let context: any RequestContext
}

extension ActionContext {
    /// The Hummingbird request that ran the action.
    ///
    /// Only a context made by `serveActions` has one; reading it in another, such as
    /// one a test made, stops the program.
    public var request: Request {
        guard let source = underlyingRequest(as: HummingbirdActionRequest.self) else {
            preconditionFailure("This ActionContext has no Hummingbird request: it was not made by serveActions.")
        }
        return source.request
    }

    /// The router's request context, if it is of type `type`: read the signed-in
    /// user from it before changing anything.
    ///
    /// ```swift
    /// let deleteTodo = Action("todo.delete", input: Int.self) { id, context in
    ///     guard let user = context.requestContext(as: AppRequestContext.self)?.identity else {
    ///         throw HTTPError(.unauthorized)
    ///     }
    ///     guard try await todos.owner(of: id) == user.id else { throw HTTPError(.forbidden) }
    ///     // …
    /// }
    /// ```
    public func requestContext<Context: RequestContext>(as type: Context.Type) -> Context? {
        underlyingRequest(as: HummingbirdActionRequest.self)?.context as? Context
    }
}
