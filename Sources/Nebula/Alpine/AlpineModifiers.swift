// Modifiers for Alpine.js's directives. See https://alpinejs.dev/directives/data.
//
// The JavaScript you pass is written into the attribute as it is (escaped as
// an attribute value, as HTML requires), so write it as you would in a template.

/// A modifier of an Alpine directive, such as `.prevent` in `x-on:submit.prevent`.
public struct AlpineModifier: Sendable, Hashable, ExpressibleByStringLiteral, CustomStringConvertible {
    public var description: String

    /// Creates a modifier from its name, without the leading dot.
    public init(_ name: String) { description = name }

    public init(stringLiteral value: String) { description = value }

    // x-on
    /// Calls `preventDefault()` on the event.
    public static let prevent = AlpineModifier("prevent")
    /// Calls `stopPropagation()` on the event.
    public static let stop = AlpineModifier("stop")
    /// Listens for the event outside the element, as for closing a dropdown.
    public static let outside = AlpineModifier("outside")
    /// Listens on `window`.
    public static let window = AlpineModifier("window")
    /// Listens on `document`.
    public static let document = AlpineModifier("document")
    /// Handles the event only once.
    public static let once = AlpineModifier("once")
    /// Handles the event only when it comes from the element itself.
    public static let `self` = AlpineModifier("self")
    /// Listens in the capture phase.
    public static let capture = AlpineModifier("capture")
    /// Marks the listener as passive.
    public static let passive = AlpineModifier("passive")
    /// Waits until no event has come for `delay` before handling it.
    public static func debounce(_ delay: Duration = .milliseconds(250)) -> AlpineModifier {
        AlpineModifier("debounce." + HXSwap.time(delay))
    }
    /// Handles at most one event every `interval`.
    public static func throttle(_ interval: Duration = .milliseconds(250)) -> AlpineModifier {
        AlpineModifier("throttle." + HXSwap.time(interval))
    }

    // Keys, for keyboard events.
    public static let enter = AlpineModifier("enter")
    public static let escape = AlpineModifier("escape")
    public static let space = AlpineModifier("space")
    public static let tab = AlpineModifier("tab")
    public static let up = AlpineModifier("up")
    public static let down = AlpineModifier("down")
    public static let shift = AlpineModifier("shift")
    public static let ctrl = AlpineModifier("ctrl")
    public static let meta = AlpineModifier("meta")

    // x-model
    /// Updates the model on `change` rather than on every keystroke.
    public static let lazy = AlpineModifier("lazy")
    /// Stores the value as a number.
    public static let number = AlpineModifier("number")
    /// Trims whitespace from the value.
    public static let trim = AlpineModifier("trim")
    /// Fills the model from the element's `value` when Alpine starts.
    public static let fill = AlpineModifier("fill")
}

/// A phase of an `x-transition`, for setting the classes of each step.
public enum AlpineTransitionPhase: String, Sendable {
    case enter
    case enterStart = "enter-start"
    case enterEnd = "enter-end"
    case leave
    case leaveStart = "leave-start"
    case leaveEnd = "leave-end"
}

extension AttributedHTML {
    /// Sets an Alpine directive with its modifiers: `x-name.modifier="value"`.
    public func alpine(
        _ directive: String,
        _ value: String? = nil,
        modifiers: [AlpineModifier] = []
    ) -> Self {
        let name = (["x-" + directive] + modifiers.map(\.description)).joined(separator: ".")
        return attribute(name, value)
    }

    /// Declares an Alpine component and its state: `.xData("{ open: false }")`.
    public func xData(_ state: String = "{}") -> Self { alpine("data", state) }
    /// Runs `script` when the element is initialized.
    public func xInit(_ script: String) -> Self { alpine("init", script) }
    /// Shows the element only while `expression` is true, by toggling `display`.
    public func xShow(_ expression: String, modifiers: AlpineModifier...) -> Self {
        alpine("show", expression, modifiers: modifiers)
    }
    /// Adds the element only while `expression` is true. Use it on a ``Template``.
    public func xIf(_ expression: String) -> Self { alpine("if", expression) }
    /// Repeats the element for each item: `.xFor("todo in todos")`. Use it on a ``Template``.
    public func xFor(_ expression: String) -> Self { alpine("for", expression) }
    /// Sets the key of each item in an `x-for`.
    public func xKey(_ expression: String) -> Self { attribute(":key", expression) }

    /// Runs `script` when `event` happens: `.xOn("click", "open = !open")`.
    public func xOn(_ event: String, _ script: String, modifiers: AlpineModifier...) -> Self {
        alpine("on:" + event, script, modifiers: modifiers)
    }
    /// Binds an attribute to an expression: `.xBind("class", "{ 'active': open }")`.
    public func xBind(_ attribute: String, _ expression: String) -> Self {
        alpine("bind:" + attribute, expression)
    }
    /// Binds the value of an input to a property, both ways.
    public func xModel(_ property: String, modifiers: AlpineModifier...) -> Self {
        alpine("model", property, modifiers: modifiers)
    }
    /// Sets the element's text to the result of `expression`.
    public func xText(_ expression: String) -> Self { alpine("text", expression) }
    /// Sets the element's inner HTML to the result of `expression`. Never use it with user input.
    public func xHTML(_ expression: String) -> Self { alpine("html", expression) }
    /// Names the element so scripts can reach it as `$refs.name`.
    public func xRef(_ name: String) -> Self { alpine("ref", name) }
    /// Hides the element until Alpine starts. ``AlpineScript`` adds the CSS this needs.
    public func xCloak() -> Self { alpine("cloak") }
    /// Runs `script` again whenever the data it reads changes.
    public func xEffect(_ script: String) -> Self { alpine("effect", script) }
    /// Makes Alpine leave the element and its children alone.
    public func xIgnore() -> Self { alpine("ignore") }
    /// Moves the element's content to the element matching `selector`. Use it on a ``Template``.
    public func xTeleport(_ selector: String) -> Self { alpine("teleport", selector) }

    /// Animates the element when `x-show` shows or hides it, with Alpine's default transition.
    public func xTransition(modifiers: AlpineModifier...) -> Self {
        alpine("transition", modifiers: modifiers)
    }
    /// Sets the CSS classes of one phase of the transition, such as Tailwind classes.
    public func xTransition(_ phase: AlpineTransitionPhase, _ classes: String) -> Self {
        alpine("transition:" + phase.rawValue, classes)
    }
}
