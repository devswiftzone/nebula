/// A control that edits several lines of text.
///
/// It is a `<textarea>` in a form, sent under `name`, with the rules of its field
/// and the value and errors of its validation, as Nebula's `TextField`:
///
/// ```swift
/// TextEditor("Bio", text: profile.bio, name: "bio", rules: [.maxLength(200)], validation: validation)
///     .rows(4)
/// ```
///
/// Send the form to an action with `onSubmit`, as any form; the editor itself
/// runs no action.
public struct TextEditor: HTML, Sendable {
    /// The label.
    public var title: String
    /// The text to show, if any.
    public var text: String?
    private var name: String
    private var rules: [FieldRule]
    private var validation: FormValidation
    private var rows: Int?
    private var isDisabled = false
    private var fieldStyle: TextFieldStyle?

    /// An editor in a form, sent under `name`, checked with `rules`, showing the
    /// value and errors of `validation`.
    public init(
        _ title: String,
        text: String? = nil,
        name: String,
        rules: [FieldRule] = [],
        validation: FormValidation = .empty
    ) {
        self.title = title
        self.text = text
        self.name = name
        self.rules = rules
        self.validation = validation
    }

    /// Sets how many lines it shows at once, as the `rows` of the `<textarea>`.
    ///
    /// ```swift
    /// TextEditor("Bio", name: "bio").rows(4)
    /// ```
    public func rows(_ rows: Int) -> Self {
        var copy = self
        copy.rows = rows
        return copy
    }

    /// Keeps the user from changing it.
    public func disabled(_ isDisabled: Bool = true) -> Self {
        var copy = self
        copy.isDisabled = isDisabled
        return copy
    }

    /// Styles the field with a ``TextFieldStyle``. Without one, the field takes
    /// the style of the form around it, such as `formStyle(.grouped)`.
    public func textFieldStyle(_ style: TextFieldStyle) -> Self {
        var copy = self
        copy.fieldStyle = style
        return copy
    }

    public var body: some HTML {
        let field = FormField(name, label: title, kind: .textArea, rules: rules)
        var textField = TextField(field, shownValidation(for: field))
        if let rows {
            textField = textField.attribute("rows", String(rows), on: .input)
        }
        if isDisabled {
            textField = textField.attribute("disabled", on: .input)
        }
        if let fieldStyle {
            textField = textField.textFieldStyle(fieldStyle)
        }
        return textField
    }

    /// The validation to show: the one sent back from the server wins; otherwise
    /// the text, unchecked, so a fresh form shows no errors.
    private func shownValidation(for field: FormField) -> FormValidation {
        if validation.value(for: field) != nil || !validation.errors(for: field).isEmpty {
            return validation
        }
        guard let text else { return validation }
        return FormValidation([name: text], fields: [])
    }
}
