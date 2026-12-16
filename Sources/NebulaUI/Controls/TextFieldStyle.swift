/// How a `TextField` looks, for `textFieldStyle(_:)`.
///
/// ```swift
/// TextField(SignupForm.email, validation).textFieldStyle(.roundedBorder)
/// ```
public struct TextFieldStyle: Sendable, Hashable {
    /// The style of the element that holds the label, input and errors.
    public var field: UIStyle
    /// The style of the label.
    public var label: UIStyle
    /// The style of the input.
    public var input: UIStyle
    /// The style of the list of errors.
    public var errors: UIStyle

    /// A style of your own.
    public init(field: UIStyle = UIStyle(), label: UIStyle = UIStyle(), input: UIStyle, errors: UIStyle = UIStyle()) {
        self.field = field
        self.label = label
        self.input = input
        self.errors = errors
    }

    private static let column = UIStyle().setting("display", "flex").setting("flex-direction", "column")
        .setting("gap", "4px")
    private static let errorList = UIStyle().setting("margin", "0").setting("padding", "0")
        .setting("list-style", "none").foregroundStyle(.red).font(.footnote)

    /// A rounded border around the input, with the label above it and the errors in red.
    public static let roundedBorder = TextFieldStyle(
        field: column,
        label: UIStyle().fontWeight(.medium),
        input: UIStyle().padding(.vertical, 8).padding(.horizontal, 10).cornerRadius(8)
            .border(Color("rgb(120 120 128 / 0.4)")).setting("font", "inherit").setting(
                "accent-color", Color.accentColor.css),
        errors: errorList
    )

    /// No border or background: the input looks like the text around it.
    public static let plain = TextFieldStyle(
        field: column,
        input: UIStyle().setting("border", "none").setting("background", "none").setting("padding", "0")
            .setting("font", "inherit").setting("outline-offset", "2px"),
        errors: errorList
    )
}

extension TextField {
    /// Styles the field with a ``TextFieldStyle``.
    public func textFieldStyle(_ style: TextFieldStyle) -> Self {
        fieldStyle { _ in style.field }
            .labelStyle { _ in style.label }
            .inputStyle { _ in style.input }
            .errorStyle { _ in style.errors }
    }

    /// Styles the element that holds the label, input and errors.
    public func fieldStyle(_ style: (UIStyle) -> UIStyle) -> Self { styling(.field, style) }

    /// Styles the label.
    public func labelStyle(_ style: (UIStyle) -> UIStyle) -> Self { styling(.label, style) }

    /// Styles the input.
    public func inputStyle(_ style: (UIStyle) -> UIStyle) -> Self { styling(.input, style) }

    /// Styles the list of errors.
    public func errorStyle(_ style: (UIStyle) -> UIStyle) -> Self { styling(.errors, style) }

    private func styling(_ part: Part, _ style: (UIStyle) -> UIStyle) -> Self {
        let css = style(UIStyle()).css
        return css.isEmpty ? self : attribute("style", css, on: part)
    }
}
