// NebulaVapor builds against Vapor 4 by default, and against Vapor 5 when the
// package's `Vapor5` trait is on. Both share this public API:
// `HTMLResponse`, `HTMLPage`, `request.htmx`, `serveNebulaScripts(at:)`, `serveLive(_:at:scope:)` and `serveDevReload(_:at:)`.
//
// The Vapor 5 code also needs NIOHTTPServer, which Vapor 5 always depends on and
// Vapor 4 never does. Tools that turn every trait on, such as the DocC plugin,
// then still build the Vapor 4 code while Vapor 4 is the resolved version.

import HTTPTypes
import Logging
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

func actionResponse(_ result: ActionResult) -> Response {
    var headers = HTTPFields()
    for header in result.htmx.headers {
        if let name = HTTPField.Name(header.name) {
            headers[name] = header.value
        }
    }
    guard let bytes = result.bytes else {
        return Response(status: HTTPResponse.Status(code: result.status), headers: headers)
    }
    headers.contentType = .html
    return Response(status: HTTPResponse.Status(code: result.status), headers: headers, body: .init(data: Data(bytes)))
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

func actionResponse(_ result: ActionResult) -> Response {
    var headers = HTTPHeaders()
    for header in result.htmx.headers {
        headers.replaceOrAdd(name: header.name, value: header.value)
    }
    let status = HTTPResponseStatus(statusCode: result.status)
    guard let bytes = result.bytes else {
        return Response(status: status, headers: headers)
    }
    headers.contentType = .html
    return Response(status: status, headers: headers, body: .init(buffer: ByteBuffer(bytes: bytes)))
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
    ///
    /// `scope` derives each connection's scope from the request, so one user's
    /// updates never reach another. Return the signed-in user's ID, or `nil` for
    /// a public connection:
    ///
    /// ```swift
    /// app.serveLive(scope: { req in req.session.data["userID"] })
    /// ```
    ///
    /// A scoped send reaches only connections of that scope; an unscoped send
    /// reaches only public connections, never scoped ones. If `scope` throws, the
    /// connection is refused: an `Abort` keeps its status, any other error
    /// answers 500.
    public func serveLive(
        _ hub: LiveHub = .shared,
        at path: String = LiveHub.defaultPath,
        scope: @escaping @Sendable (Request) async throws -> String? = { _ in nil }
    ) {
        finishLiveOnShutdown(hub)
        // The element type is inferred, as Vapor 5 does not re-export `PathComponent`.
        let group = grouped(path.split(separator: "/").map { .init(stringLiteral: String($0)) })
        group.get { request -> Response in
            liveResponse(await hub.connect(scope: try await scope(request)))
        }
    }
}

extension Application {
    /// Serves dev reload at `path`, where ``DevReloadScript`` connects, so open
    /// pages refresh when the server restarts. For development only:
    ///
    /// ```swift
    /// if app.environment == .development {
    ///     app.serveDevReload()
    /// }
    /// ```
    ///
    /// The connections are closed when the app shuts down, so shutdown does not
    /// wait for them.
    public func serveDevReload(_ reload: DevReload = .shared, at path: String = DevReload.defaultPath) {
        finishLiveOnShutdown(reload.hub)
        // The element type is inferred, as Vapor 5 does not re-export `PathComponent`.
        let group = grouped(path.split(separator: "/").map { .init(stringLiteral: String($0)) })
        group.get { _ -> Response in
            liveResponse(await reload.connect())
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

extension RoutesBuilder {
    /// Serves server actions at `path`, where NebulaUI's event modifiers, such as
    /// `.onClick(action)`, post to.
    ///
    /// ```swift
    /// let increment = Action("counter.increment") { _ in
    ///     let count = await counter.increment()
    ///     await LiveHub.shared.send(.counter) { Counter(count: count) }
    /// }
    ///
    /// app.serveActions(increment)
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
    /// `authorize:` check, which reads `context.request`:
    ///
    /// ```swift
    /// app.grouped(UserSessionAuthenticator(), User.guardMiddleware()).serveActions(actions)
    /// ```
    ///
    /// After the `HX-Request` check and before the input converts or the action runs,
    /// the action's `authorize:` check runs; `false` or a thrown error answers 403 and
    /// the action does not run. A thrown error's description is logged server-side at
    /// warning level through `request.logger`; a deliberate policy denial (`false`) is
    /// not logged. The response is a bare 403 either way: the cause never appears in
    /// its body or headers.
    public func serveActions(
        _ actions: any ServerAction...,
        at path: String = ActionRegistry.defaultPath,
        requiresHTMXHeader: Bool = true
    ) {
        serveActions(actions, at: path, requiresHTMXHeader: requiresHTMXHeader)
    }

    /// Serves server actions at `path`, as the variadic `serveActions` does.
    public func serveActions(
        _ actions: [any ServerAction],
        at path: String = ActionRegistry.defaultPath,
        requiresHTMXHeader: Bool = true
    ) {
        let registry = ActionRegistry(actions)
        // The element type is inferred, as Vapor 5 does not re-export `PathComponent`.
        let group = grouped(path.split(separator: "/").map { .init(stringLiteral: String($0)) })
        group.post(":action") { request -> Response in
            if requiresHTMXHeader, !request.htmx.isRequest {
                throw Abort(.forbidden)
            }
            guard let name = request.parameters.get("action") else {
                throw Abort(.notFound)
            }
            // An action run by a click sends no body.
            let form = (try? await request.formValues()) ?? FormValues()
            let context = ActionContext(form: form, htmx: request.htmx, request: request)
            do {
                guard let result = try await registry.run(name, context: context) else {
                    throw Abort(.notFound)
                }
                return actionResponse(result)
            } catch ActionError.forbidden(action: let action, cause: let cause) {
                // A thrown authorize error is a fault the operator must see; a policy
                // denial (cause nil) is normal operation and stays silent.
                if let cause {
                    #if Vapor5 && canImport(NIOHTTPServer)
                    // Vapor 5 has no per-request logger; the server binds a request-scoped
                    // task-local logger around the responder chain.
                    Logger.current.warning("Server action \(action) refused: authorize threw \(cause)")
                    #else
                    request.logger.warning("Server action \(action) refused: authorize threw \(cause)")
                    #endif
                }
                throw Abort(.forbidden)
            } catch is ActionError {
                throw Abort(.badRequest)
            }
        }
    }
}

extension ActionContext {
    /// The Vapor request that ran the action, to read the signed-in user or the
    /// session before changing anything:
    ///
    /// ```swift
    /// let deleteTodo = Action("todo.delete", input: Int.self) { id, context in
    ///     let user = try context.request.auth.require(User.self)
    ///     guard try await Todo.find(id, on: context.request.db)?.$owner.id == user.id else {
    ///         throw Abort(.forbidden)
    ///     }
    ///     // …
    /// }
    /// ```
    ///
    /// Only a context made by `serveActions` has one; reading it in another, such as
    /// one a test made, stops the program.
    public var request: Request {
        guard let request = underlyingRequest(as: Request.self) else {
            preconditionFailure("This ActionContext has no Vapor request: it was not made by serveActions.")
        }
        return request
    }
}
