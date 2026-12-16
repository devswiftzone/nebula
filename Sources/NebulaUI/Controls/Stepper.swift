/// A control that adds to or takes from a whole number, one step at a time.
///
/// With an action, each button runs it with the new value. The buttons stop at
/// the ends of the range:
///
/// ```swift
/// Stepper("Font size", value: settings.fontSize, in: 12...24, step: 2, action: setFontSize)
/// ```
///
/// With a `name`, it is a number input in a form.
public struct Stepper: HTML {
    /// The label.
    public var title: String
    /// The current value.
    public var value: Int
    /// The values it can take.
    public var bounds: ClosedRange<Int>
    /// How much each button adds or takes.
    public var step: Int
    private var action: Action<Int>?
    private var name: String?
    private var isDisabled = false

    /// A stepper whose buttons run `action` with the new value.
    public init(
        _ title: String,
        value: Int,
        in bounds: ClosedRange<Int> = Int.min...Int.max,
        step: Int = 1,
        action: Action<Int>
    ) {
        self.title = title
        self.value = value
        self.bounds = bounds
        self.step = step
        self.action = action
    }

    /// A number input in a form, sent under `name`.
    public init(
        _ title: String, value: Int, in bounds: ClosedRange<Int> = Int.min...Int.max, step: Int = 1, name: String
    ) {
        self.title = title
        self.value = value
        self.bounds = bounds
        self.step = step
        self.name = name
    }

    /// Keeps the user from changing it.
    public func disabled(_ isDisabled: Bool = true) -> Self {
        var copy = self
        copy.isDisabled = isDisabled
        return copy
    }

    public var body: some HTML {
        if let action {
            Div {
                Span(title)
                stepButton("−", label: "Decrease", to: decreased, enabled: value > bounds.lowerBound, action: action)
                Span("\(value)")
                    .aria("live", "polite")
                    .uiStyle(
                        UIStyle().setting("min-width", "2ch").multilineTextAlignment(.center)
                            .setting("font-variant-numeric", "tabular-nums")
                    )
                stepButton("+", label: "Increase", to: increased, enabled: value < bounds.upperBound, action: action)
            }
            .role("group")
            .aria("label", title)
            .uiStyle(UIStyle().setting("display", "inline-flex").setting("align-items", "center").setting("gap", "8px"))
        } else {
            Label {
                Span(title)
                Input()
                    .type("number")
                    .name(name ?? "")
                    .value(String(value))
                    .step(String(step))
                    .attribute("min", String(bounds.lowerBound), when: bounds.lowerBound != Int.min)
                    .attribute("max", String(bounds.upperBound), when: bounds.upperBound != Int.max)
                    .disabled(isDisabled)
                    .uiStyle(UIStyle().frame(width: .em(5)))
            }
            .uiStyle(UIStyle().setting("display", "inline-flex").setting("align-items", "center").setting("gap", "8px"))
        }
    }

    private var decreased: Int {
        let (result, overflow) = value.subtractingReportingOverflow(step)
        return overflow ? bounds.lowerBound : Swift.max(result, bounds.lowerBound)
    }

    private var increased: Int {
        let (result, overflow) = value.addingReportingOverflow(step)
        return overflow ? bounds.upperBound : Swift.min(result, bounds.upperBound)
    }

    private func stepButton(
        _ symbol: String,
        label: String,
        to newValue: Int,
        enabled: Bool,
        action: Action<Int>
    ) -> some HTML {
        Button(symbol)
            .type("button")
            .aria("label", label)
            .onClick(action, newValue)
            .disabled(isDisabled || !enabled)
            .uiStyle(
                ButtonStyle.bordered.base.frame(width: 32, height: 32).setting("padding", "0")
                    .opacity(isDisabled || !enabled ? 0.4 : 1)
            )
            .style(when: .hover.and(.enabled)) { $0.background(.accent(25)) }
            .pressedState()
            .focusRing()
    }
}
