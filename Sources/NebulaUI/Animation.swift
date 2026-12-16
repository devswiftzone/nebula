// Animation. `transition` animates a view that `visible(when:)` shows or hides,
// with Alpine.js, and a view that htmx swaps into the page. `animation` eases
// every change of the view's style. Both stand still for people who ask for less
// motion.

/// How a view enters and leaves, for `transition(_:)`.
///
/// ```swift
/// P("Saved").visible(when: "saved").transition(.opacity)
/// Menu().transition(.scale.combined(with: .opacity))
/// ```
public struct Transition: Sendable, Hashable {
    /// The view's style while it is out of sight, before entering and after leaving.
    public var hidden: UIStyle

    /// A transition from `hidden`, the style the view enters from and leaves to.
    public init(hidden: UIStyle) {
        self.hidden = hidden
    }

    /// Fades in and out.
    public static let opacity = Transition(hidden: UIStyle().opacity(0))
    /// Grows from small and shrinks back, from 90%.
    public static let scale = scale(0.9)
    /// Slides in from the leading edge and out to it.
    public static let slide = move(edge: .leading)

    /// Grows from `scale` and shrinks back to it.
    public static func scale(_ scale: Double) -> Transition {
        Transition(hidden: UIStyle().scaleEffect(scale))
    }

    /// Moves in from `edge`, a whole size away, and out to it. Leading is left.
    public static func move(edge: Edge.Set) -> Transition {
        let offset: String
        if edge.contains(.top) {
            offset = "0 -100%"
        } else if edge.contains(.bottom) {
            offset = "0 100%"
        } else if edge.contains(.trailing) {
            offset = "100% 0"
        } else {
            offset = "-100% 0"
        }
        return Transition(hidden: UIStyle().setting("translate", offset))
    }

    /// Moves `y` down (or up, if negative) and fades.
    public static func offset(y: Length) -> Transition {
        Transition(hidden: UIStyle().setting("translate", "0 \(y.css)").opacity(0))
    }

    /// This transition and `other` at once.
    public func combined(with other: Transition) -> Transition {
        var style = hidden
        for declaration in other.hidden.declarations {
            style = style.setting(declaration.property, declaration.value)
        }
        return Transition(hidden: style)
    }
}

/// How a change eases, for `animation(_:)`.
public struct Animation: Sendable, Hashable {
    /// The CSS timing function.
    public var timingFunction: String
    /// How long the change takes, in seconds.
    public var duration: Double
    /// How long before the change starts, in seconds.
    public var delay: Double = 0

    /// An animation with a CSS timing function, such as `steps(4)`.
    public init(timingFunction: String, duration: Double) {
        self.timingFunction = timingFunction
        self.duration = duration
    }

    /// Slow at both ends.
    public static func easeInOut(duration: Double = 0.35) -> Animation {
        Animation(timingFunction: "ease-in-out", duration: duration)
    }

    /// Slow at the start.
    public static func easeIn(duration: Double = 0.35) -> Animation {
        Animation(timingFunction: "ease-in", duration: duration)
    }

    /// Slow at the end.
    public static func easeOut(duration: Double = 0.35) -> Animation {
        Animation(timingFunction: "ease-out", duration: duration)
    }

    /// At one speed.
    public static func linear(duration: Double = 0.35) -> Animation {
        Animation(timingFunction: "linear", duration: duration)
    }

    /// Like a spring: `bounce` from 0, which settles without passing the end, to 1.
    public static func spring(duration: Double = 0.5, bounce: Double = 0.3) -> Animation {
        let overshoot = 1 + Swift.min(Swift.max(bounce, 0), 1) * 1.87
        let timing = bounce <= 0 ? "cubic-bezier(0.2, 0, 0, 1)" : "cubic-bezier(0.34, \(format(overshoot)), 0.64, 1)"
        return Animation(timingFunction: timing, duration: duration)
    }

    /// `easeInOut`, for a third of a second.
    public static let `default` = easeInOut()

    /// This animation, starting `delay` seconds late.
    public func delay(_ delay: Double) -> Animation {
        var copy = self
        copy.delay = delay
        return copy
    }

    var timing: String {
        "\(format(duration))s \(timingFunction)" + (delay > 0 ? " \(format(delay))s" : "")
    }
}

extension AttributedHTML {
    /// Animates the view as `visible(when:)` shows or hides it, and as htmx swaps
    /// it into the page.
    ///
    /// ```swift
    /// Div { menuItems }
    ///     .visible(when: "open")
    ///     .transition(.scale(0.95).combined(with: .opacity))
    /// ```
    ///
    /// htmx animates the top elements of the content it swaps in, so a whole live
    /// region fades in when the view is the region's content.
    public func transition(_ transition: Transition, animation: Animation = .easeOut(duration: 0.2)) -> Self {
        let hidden = transition.hidden
        guard !hidden.isEmpty else { return self }
        let properties = hidden.declarations.map(\.property).joined(separator: ", ")
        let (className, rule) = StyleCondition().rule(for: hidden)
        var element =
            uiStyle(
                UIStyle()
                    .setting("transition-property", properties)
                    .setting("transition-duration", format(animation.duration) + "s")
                    .setting("transition-timing-function", animation.timingFunction)
            )
            .attribute("x-transition:enter-start", className)
            .attribute("x-transition:leave-end", className)
            .style(when: .custom(selector: ".htmx-added")) { _ in hidden }
            .style(when: .reducedMotion) { $0.setting("transition", "none") }
        element.attributes.set(.styleRule(className, rule))
        return element
    }

    /// Eases every change of the view's style, such as a new color after a live
    /// update, or a hover style.
    ///
    /// `nil` turns animation off.
    public func animation(_ animation: Animation?) -> Self {
        guard let animation else { return uiStyle(UIStyle().setting("transition", "none")) }
        return uiStyle(UIStyle().setting("transition", "all " + animation.timing))
            .style(when: .reducedMotion) { $0.setting("transition", "none") }
    }
}

extension HTML {
    /// Animates the view as it is shown, hidden or swapped in.
    ///
    /// The HTML is wrapped in a `<div>` that takes the transition.
    public func transition(_ transition: Transition, animation: Animation = .easeOut(duration: 0.2)) -> Div<Self> {
        Div { self }.transition(transition, animation: animation)
    }

    /// Eases every change of the view's style.
    ///
    /// The HTML is wrapped in a `<div>` that takes the animation.
    public func animation(_ animation: Animation?) -> Div<Self> {
        Div { self }.animation(animation)
    }
}
