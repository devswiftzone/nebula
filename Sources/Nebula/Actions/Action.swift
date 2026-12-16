// Server actions: named pieces of server code that a page runs with an event,
// such as a click, without a route or a URL of its own. NebulaUI's `.onClick` and
// the other event modifiers trigger them; the server integrations serve them with
// `serveActions`.

/// A value an action receives from the page, such as the id of the row clicked.
///
/// It travels as text, so it must convert to and from a string.
public protocol ActionInput: LosslessStringConvertible, Sendable {}

extension Int: ActionInput {}
extension String: ActionInput {}
extension Double: ActionInput {}
extension Bool: ActionInput {}

/// The input of an action that receives nothing from the page.
public struct NoInput: ActionInput {
    /// Creates the empty input.
    public init() {}

    /// Creates the empty input from any text.
    public init?(_ description: String) {
        self.init()
    }

    public var description: String { "" }
}

/// What an action knows about the request that ran it.
///
/// Use the server's request to check who is asking before changing anything:
/// `context.request` in NebulaVapor, and `context.request` and
/// `context.requestContext(as:)` in NebulaHummingbird.
public struct ActionContext: Sendable {
    /// The values sent with the request: the fields of the form, for an action run
    /// from a form, and the action's input under `value`.
    public let form: FormValues
    /// The htmx headers of the request.
    public let htmx: HXRequest
    private let underlyingRequest: (any Sendable)?

    /// Creates a context. The server integrations make it for you, with their own
    /// request in `request`; tests can leave it out.
    public init(form: FormValues, htmx: HXRequest, request: (any Sendable)? = nil) {
        self.form = form
        self.htmx = htmx
        self.underlyingRequest = request
    }

    /// The server's own request, if it is of type `type`. The server integrations
    /// wrap this in a typed property.
    public func underlyingRequest<Request>(as type: Request.Type) -> Request? {
        underlyingRequest as? Request
    }
}

/// What an action sends back to the element that ran it.
///
/// Most actions change state and send the new HTML to every page through a
/// ``LiveHub``, and answer with ``none``. An action made with
/// ``Action/init(responding:_:)`` can also answer with HTML, for example a form
/// with its errors, for the element's target.
public struct ActionResult: Sendable {
    /// The response's status code.
    public let status: Int
    /// The htmx headers to send.
    public let htmx: HXResponse
    /// The rendered HTML, or `nil` for an empty response.
    public let bytes: [UInt8]?

    /// An empty response (204), so htmx changes nothing.
    public static let none = ActionResult(status: 204, htmx: HXResponse(), bytes: nil)

    /// HTML for the element's target.
    public static func html<Content: HTML>(
        status: Int = 200,
        htmx: HXResponse = HXResponse(),
        @HTMLBuilder _ content: () -> Content
    ) -> ActionResult {
        var bytes: [UInt8] = []
        content().render(into: &bytes)
        return ActionResult(status: status, htmx: htmx, bytes: bytes)
    }

    /// An empty response with htmx headers, for example to trigger an event.
    public static func headers(_ htmx: HXResponse, status: Int = 204) -> ActionResult {
        ActionResult(status: status, htmx: htmx, bytes: nil)
    }
}

/// An error that keeps an action from running.
public enum ActionError: Error, Equatable, Sendable {
    /// The page sent a value that does not convert to the action's input.
    case invalidInput(action: String, value: String?)
}

/// A piece of server code that a page runs with an event, by name.
///
/// ```swift
/// let increment = Action("counter.increment") { _ in
///     let count = await counter.increment()
///     await LiveHub.shared.send(.counter) { Counter(count: count) }
/// }
///
/// let toggle = Action("todo.toggle", input: Int.self) { id, _ in
///     let todos = await store.toggle(id: id)
///     await LiveHub.shared.send(.todos) { TodoList(todos: todos) }
/// }
///
/// app.serveActions(increment, toggle)
///
/// // In a page, with NebulaUI
/// Button("+1").onClick(increment)
/// Input().type("checkbox").onChange(toggle, todo.id)
/// ```
///
/// Names must be unique among the actions you serve.
///
/// The page sends the action's input, so a user can change it: anyone can post
/// `value=8` instead of `value=7`. Treat it like any other request data, and check
/// in the action that the user may do what it asks, with the server's request in
/// the ``ActionContext``.
public struct Action<Input: ActionInput>: ServerAction {
    /// The action's name, which is part of its URL.
    public let name: String
    private let body: @Sendable (Input, ActionContext) async throws -> ActionResult

    /// Creates an action that receives `input` from the page and answers with nothing.
    public init(
        _ name: String,
        input: Input.Type,
        perform: @escaping @Sendable (Input, ActionContext) async throws -> Void
    ) {
        self.name = name
        body = { input, context in
            try await perform(input, context)
            return .none
        }
    }

    /// Creates an action that receives `input` from the page and answers with a result,
    /// such as HTML for the element's target.
    public init(
        responding name: String,
        input: Input.Type,
        _ respond: @escaping @Sendable (Input, ActionContext) async throws -> ActionResult
    ) {
        self.name = name
        body = respond
    }

    /// Runs the action with `input`.
    public func callAsFunction(_ input: Input, context: ActionContext) async throws -> ActionResult {
        try await body(input, context)
    }

    public func run(value: String?, context: ActionContext) async throws -> ActionResult {
        guard let input = Input(value ?? "") else {
            throw ActionError.invalidInput(action: name, value: value)
        }
        return try await body(input, context)
    }
}

extension Action where Input == NoInput {
    /// Creates an action that receives nothing from the page and answers with nothing.
    public init(_ name: String, perform: @escaping @Sendable (ActionContext) async throws -> Void) {
        self.init(name, input: NoInput.self) { _, context in try await perform(context) }
    }

    /// Creates an action that receives nothing from the page and answers with a result,
    /// such as HTML for the element's target.
    ///
    /// ```swift
    /// let preview = Action(responding: "note.preview") { context in
    ///     .html { NotePreview(text: context.form["text"] ?? "") }
    /// }
    /// ```
    public init(responding name: String, _ respond: @escaping @Sendable (ActionContext) async throws -> ActionResult) {
        self.init(responding: name, input: NoInput.self) { _, context in try await respond(context) }
    }
}

/// An action of any input type, so different actions can be served together.
///
/// ``Action`` is the only type you need; this protocol is what `serveActions` takes.
public protocol ServerAction: Sendable {
    /// The action's name, which is part of its URL.
    var name: String { get }
    /// Runs the action with the value the page sent, converting it to the input type.
    func run(value: String?, context: ActionContext) async throws -> ActionResult
}

extension ServerAction {
    /// The URL path the action is served at, under `basePath`.
    public func path(basePath: String = ActionRegistry.defaultPath) -> String {
        (basePath.hasSuffix("/") ? basePath : basePath + "/") + name
    }
}

/// The served actions, by name. The server integrations make one in `serveActions`.
public struct ActionRegistry: Sendable {
    /// The path actions are served under by default, and that NebulaUI's event
    /// modifiers post to.
    public static let defaultPath = "/_nebula/actions"

    private let actions: [String: any ServerAction]

    /// Collects `actions`. Two actions with the same name are a programming error.
    public init(_ actions: [any ServerAction]) {
        var byName: [String: any ServerAction] = [:]
        for action in actions {
            precondition(byName[action.name] == nil, "Two server actions are named \"\(action.name)\".")
            byName[action.name] = action
        }
        self.actions = byName
    }

    /// The names of the served actions.
    public var names: [String] { actions.keys.sorted() }

    /// Runs the action named `name` with the request's values, or returns `nil` if
    /// there is no such action. The action's input is the form value `value`.
    public func run(_ name: String, context: ActionContext) async throws -> ActionResult? {
        guard let action = actions[name] else { return nil }
        return try await action.run(value: context.form["value"], context: context)
    }
}
