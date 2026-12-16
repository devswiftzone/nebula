/// One choice of a ``Picker``.
public struct PickerOption<Value: ActionInput & Equatable>: Sendable {
    /// The text shown.
    public var label: String
    /// The value sent when it is picked.
    public var value: Value

    /// A choice that shows `label` and sends `value`.
    public init(_ label: String, value: Value) {
        self.label = label
        self.value = value
    }
}

/// How a ``Picker`` shows its choices.
public enum PickerStyle: Sendable, Hashable {
    /// A drop-down menu (`<select>`).
    case menu
    /// A row of buttons, one per choice, the chosen one raised.
    case segmented
    /// A list of radio buttons.
    case radioGroup
}

/// A control that picks one value from a list.
///
/// With an action, picking a choice runs it with the choice's value:
///
/// ```swift
/// Picker("Theme", selection: settings.theme, options: [
///     PickerOption("Light", value: "light"),
///     PickerOption("Dark", value: "dark"),
/// ], action: setTheme)
/// .pickerStyle(.segmented)
/// ```
///
/// With a `name`, it is a `<select>` or radio buttons in a form. In a form,
/// ``PickerStyle/segmented`` shows radio buttons, as it needs an action to show
/// the choice.
///
/// Values travel as text. To pick from an enum, conform it to `ActionInput`:
///
/// ```swift
/// enum Theme: String, ActionInput {
///     case light, dark
///     init?(_ description: String) { self.init(rawValue: description) }
///     var description: String { rawValue }
/// }
/// ```
public struct Picker<Value: ActionInput & Equatable>: HTML {
    /// The label.
    public var title: String
    /// The chosen value, if any.
    public var selection: Value?
    /// The choices.
    public var options: [PickerOption<Value>]
    private var action: Action<Value>?
    private var name: String
    private var style: PickerStyle = .menu
    private var isDisabled = false

    /// A picker that runs `action` with the value picked.
    public init(_ title: String, selection: Value, options: [PickerOption<Value>], action: Action<Value>) {
        self.title = title
        self.selection = selection
        self.options = options
        self.action = action
        self.name = "value"
    }

    /// A picker in a form, sent under `name`.
    public init(_ title: String, selection: Value?, options: [PickerOption<Value>], name: String) {
        self.title = title
        self.selection = selection
        self.options = options
        self.name = name
    }

    /// Sets how the choices are shown.
    public func pickerStyle(_ style: PickerStyle) -> Self {
        var copy = self
        copy.style = style
        return copy
    }

    /// Keeps the user from changing it.
    public func disabled(_ isDisabled: Bool = true) -> Self {
        var copy = self
        copy.isDisabled = isDisabled
        return copy
    }

    public var body: some HTML {
        if style == .segmented, let action {
            segmented(action)
        } else if style == .menu {
            menu
        } else {
            radioGroup
        }
    }

    private var menu: some HTML {
        var select = Select {
            ForEach(options.indices.map { $0 }) { index in
                let option = options[index]
                Option(option.label).value(option.value.description).selected(option.value == selection)
            }
        }
        .name(name)
        .disabled(isDisabled)
        .uiStyle(UIStyle().padding(.vertical, 6).padding(.horizontal, 8).cornerRadius(8).setting("font", "inherit"))
        .focusRing()
        if let action {
            select = select.on(.change, action)
        }
        return Label {
            Span(title)
            select
        }
        .uiStyle(UIStyle().setting("display", "inline-flex").setting("align-items", "center").setting("gap", "8px"))
    }

    private func segmented(_ action: Action<Value>) -> some HTML {
        Div {
            ForEach(options.indices.map { $0 }) { index in
                let option = options[index]
                let isSelected = option.value == selection
                Button(option.label)
                    .type("button")
                    .role("radio")
                    .aria("checked", isSelected ? "true" : "false")
                    .onClick(action, option.value)
                    .disabled(isDisabled)
                    .uiStyle(segmentStyle(isSelected: isSelected))
                    .pressedState()
                    .focusRing()
            }
        }
        .role("radiogroup")
        .aria("label", title)
        .uiStyle(
            UIStyle()
                .setting("display", "inline-flex")
                .setting("gap", "2px")
                .padding(2)
                .cornerRadius(9)
                .background(Color("rgb(120 120 128 / 0.16)"))
                .opacity(isDisabled ? 0.5 : 1)
        )
    }

    private func segmentStyle(isSelected: Bool) -> UIStyle {
        var style = ButtonStyle.plain.base
            .padding(.vertical, 4)
            .padding(.horizontal, 12)
            .cornerRadius(7)
            .fontWeight(.medium)
            .setting("transition", "background-color 0.15s ease")
        if isSelected {
            style = style.background(Color(light: .white, dark: Color("#636366")))
                .shadow(color: Color.black.opacity(0.15), radius: 3, y: 1)
        }
        return style
    }

    private var radioGroup: some HTML {
        Fieldset {
            Legend(title).uiStyle(UIStyle().setting("padding", "0").padding(.bottom, 4))
            ForEach(options.indices.map { $0 }) { index in
                let option = options[index]
                Label {
                    radio(option)
                    Span(option.label)
                }
                .uiStyle(UIStyle().setting("display", "flex").setting("align-items", "center").setting("gap", "8px"))
            }
        }
        .disabled(isDisabled)
        .uiStyle(
            UIStyle().setting("border", "none").setting("padding", "0").setting("margin", "0")
                .setting("display", "flex").setting("flex-direction", "column").setting("gap", "6px")
        )
    }

    private func radio(_ option: PickerOption<Value>) -> some HTML {
        var input = Input()
            .type("radio")
            .name(name)
            .value(option.value.description)
            .checked(option.value == selection)
            .uiStyle(UIStyle().setting("accent-color", Color.accentColor.css))
        if let action {
            input = input.on(.change, action)
        }
        return input
    }
}
