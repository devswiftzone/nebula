// Interactions. The event modifiers, such as `onClick`, run a server action: the
// browser posts to it with htmx, and the action sends the new HTML to every page
// through a `LiveHub`.

/// A browser event that runs a server action.
public struct UIEvent: Sendable, Hashable, ExpressibleByStringLiteral {
    /// The event, written as an htmx trigger.
    public let trigger: String

    /// An event written as an htmx trigger, such as `keyup[key=='Enter']` or
    /// `input changed delay:300ms`.
    public init(_ trigger: String) {
        self.trigger = trigger
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }

    public static let click = UIEvent("click")
    public static let doubleClick = UIEvent("dblclick")
    /// The pointer moves onto the element.
    public static let mouseEnter = UIEvent("mouseenter")
    /// The pointer moves off the element.
    public static let mouseLeave = UIEvent("mouseleave")
    /// An input's value changes and the input loses focus, or a checkbox is ticked.
    public static let change = UIEvent("change")
    /// A form is sent.
    public static let submit = UIEvent("submit")
    /// The element gets focus.
    public static let focus = UIEvent("focus")
    /// The element loses focus.
    public static let blur = UIEvent("blur")
    /// The user types in an input; the action runs once they pause for `delay`.
    public static func input(delay: Duration = .milliseconds(300)) -> UIEvent {
        let milliseconds = delay.components.seconds * 1000 + delay.components.attoseconds / 1_000_000_000_000_000
        return UIEvent("input changed delay:\(milliseconds)ms")
    }
}

extension AttributedHTML {
    /// Runs `action` on the server when `event` happens.
    ///
    /// By default the response is not swapped into the page: the action sends the new
    /// HTML to every page through a `LiveHub`. To put HTML the action returns
    /// somewhere, pass `target` and `swap`.
    ///
    /// An element runs one server action: a second `on` replaces the first.
    ///
    /// - Parameters:
    ///   - event: What runs the action.
    ///   - action: The action to run.
    ///   - value: The action's input, sent as the form value `value`.
    ///   - target: Where HTML the action returns goes.
    ///   - swap: How that HTML goes in.
    ///   - basePath: Where the actions are served; it must match `serveActions(at:)`.
    public func on(
        _ event: UIEvent,
        _ action: some ServerAction,
        value: String? = nil,
        target: HXTarget? = nil,
        swap: HXSwap = .outerHTML,
        basePath: String = ActionRegistry.defaultPath
    ) -> Self {
        var element =
            self
            .hxPost(action.path(basePath: basePath))
            .hxTrigger(HXTrigger(stringLiteral: event.trigger))
        if let target {
            element = element.hxTarget(target).hxSwap(swap)
        } else {
            element = element.hxSwap(.none)
        }
        if let value {
            element = element.hxVals(["value": value])
        }
        return element
    }

    /// Runs `action` on the server when the element is clicked.
    public func onClick(_ action: Action<NoInput>, target: HXTarget? = nil, swap: HXSwap = .outerHTML) -> Self {
        on(.click, action, target: target, swap: swap)
    }

    /// Runs `action` on the server with `value` when the element is clicked.
    public func onClick<Input>(
        _ action: Action<Input>,
        _ value: Input,
        target: HXTarget? = nil,
        swap: HXSwap = .outerHTML
    ) -> Self {
        on(.click, action, value: value.description, target: target, swap: swap)
    }

    /// Runs `action` on the server when the element is double-clicked.
    public func onDoubleClick(_ action: Action<NoInput>) -> Self {
        on(.doubleClick, action)
    }

    /// Runs `action` on the server with `value` when the element is double-clicked.
    public func onDoubleClick<Input>(_ action: Action<Input>, _ value: Input) -> Self {
        on(.doubleClick, action, value: value.description)
    }

    /// Runs `action` on the server when the pointer moves onto the element.
    public func onHover(_ action: Action<NoInput>) -> Self {
        on(.mouseEnter, action)
    }

    /// Runs `action` on the server with `value` when the pointer moves onto the element.
    public func onHover<Input>(_ action: Action<Input>, _ value: Input) -> Self {
        on(.mouseEnter, action, value: value.description)
    }

    /// Runs `action` on the server when the pointer moves onto the element.
    public func onMouseEnter(_ action: Action<NoInput>) -> Self {
        on(.mouseEnter, action)
    }

    /// Runs `action` on the server with `value` when the pointer moves onto the element.
    public func onMouseEnter<Input>(_ action: Action<Input>, _ value: Input) -> Self {
        on(.mouseEnter, action, value: value.description)
    }

    /// Runs `action` on the server when the pointer moves off the element.
    public func onMouseLeave(_ action: Action<NoInput>) -> Self {
        on(.mouseLeave, action)
    }

    /// Runs `action` on the server with `value` when the pointer moves off the element.
    public func onMouseLeave<Input>(_ action: Action<Input>, _ value: Input) -> Self {
        on(.mouseLeave, action, value: value.description)
    }

    /// Runs `action` on the server when an input changes. The input's own value is
    /// sent under its `name`.
    public func onChange(_ action: Action<NoInput>) -> Self {
        on(.change, action)
    }

    /// Runs `action` on the server with `value` when an input changes, such as a
    /// checkbox that ticks a to-do.
    public func onChange<Input>(_ action: Action<Input>, _ value: Input) -> Self {
        on(.change, action, value: value.description)
    }

    /// Runs `action` on the server when a form is sent, with the form's fields in
    /// ``ActionContext/form``. Pass `target` to show HTML the action returns, such
    /// as the form with its errors.
    public func onSubmit(_ action: Action<NoInput>, target: HXTarget? = nil, swap: HXSwap = .outerHTML) -> Self {
        on(.submit, action, target: target, swap: swap)
    }
}
