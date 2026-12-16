/// A control that picks a number from a range by dragging.
///
/// With an action, the slider runs it with the new value when the user lets go:
///
/// ```swift
/// Slider("Volume", value: settings.volume, in: 0...100, step: 5, action: setVolume)
/// ```
///
/// With a `name`, it is a range input in a form.
public struct Slider: HTML {
    /// The label, read by screen readers and shown above the slider.
    public var title: String
    /// The current value.
    public var value: Double
    /// The values it can take.
    public var bounds: ClosedRange<Double>
    /// The distance between values.
    public var step: Double?
    private var action: Action<Double>?
    private var name: String
    private var isDisabled = false
    private var showsTitle = true

    /// A slider that runs `action` with the new value.
    public init(
        _ title: String,
        value: Double,
        in bounds: ClosedRange<Double> = 0...1,
        step: Double? = nil,
        action: Action<Double>
    ) {
        self.title = title
        self.value = value
        self.bounds = bounds
        self.step = step
        self.action = action
        self.name = "value"
    }

    /// A range input in a form, sent under `name`.
    public init(
        _ title: String,
        value: Double,
        in bounds: ClosedRange<Double> = 0...1,
        step: Double? = nil,
        name: String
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

    /// Hides the title, which screen readers still read.
    public func labelsHidden() -> Self {
        var copy = self
        copy.showsTitle = false
        return copy
    }

    public var body: some HTML {
        Label {
            if showsTitle {
                Span(title)
            }
            input
        }
        .uiStyle(UIStyle().setting("display", "flex").setting("flex-direction", "column").setting("gap", "4px"))
    }

    private var input: Input {
        var input = Input()
            .type("range")
            .name(name)
            .min(format(bounds.lowerBound))
            .max(format(bounds.upperBound))
            .step(step.map(format) ?? "any")
            .value(format(min(max(value, bounds.lowerBound), bounds.upperBound)))
            .disabled(isDisabled)
            .uiStyle(UIStyle().setting("width", "100%").setting("accent-color", Color.accentColor.css))
            .focusRing()
        if !showsTitle {
            input = input.aria("label", title)
        }
        if let action {
            input = input.on(.change, action)
        }
        return input
    }
}
