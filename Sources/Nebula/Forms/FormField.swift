/// A form field: its name, label, kind and rules, declared once.
///
/// The same field renders the input, with the attributes that make the browser
/// check its rules, and validates the submitted value on the server:
///
/// ```swift
/// enum SignupForm {
///     static let email = FormField("email", label: "Email", kind: .email, rules: [.required, .email()])
///     static let fields = [email]
/// }
///
/// // In the page
/// TextField(SignupForm.email, validation)
///
/// // On the server
/// let validation = FormValidation(try await req.formValues(), fields: SignupForm.fields)
/// ```
public struct FormField: Sendable {
    /// The kind of input, which sets its `type`, or makes it a `<textarea>`.
    public enum Kind: String, Sendable {
        /// One line of text.
        case text
        /// An email address.
        case email
        /// A password. Its value is never sent back to the page.
        case password
        /// A number.
        case number
        /// A search term.
        case search
        /// A phone number.
        case tel
        /// A URL.
        case url
        /// Several lines of text, in a `<textarea>`.
        case textArea
        /// A date, picked from a calendar. The value is `yyyy-mm-dd`.
        case date
        /// A time of day. The value is `hh:mm`.
        case time
        /// A date and time, without a time zone. The value is `yyyy-mm-ddThh:mm`.
        case dateTimeLocal = "datetime-local"
        /// A color, picked from a color well. The value is `#rrggbb`.
        case color
    }

    /// The name the value is sent under.
    public let name: String
    /// The text of the field's label.
    public let label: String
    /// The kind of input.
    public let kind: Kind
    /// The text shown in the empty input.
    public let placeholder: String?
    /// The rules the value must follow.
    public let rules: [FieldRule]

    /// Creates a field.
    public init(
        _ name: String,
        label: String,
        kind: Kind = .text,
        placeholder: String? = nil,
        rules: [FieldRule] = []
    ) {
        self.name = name
        self.label = label
        self.kind = kind
        self.placeholder = placeholder
        self.rules = rules
    }

    /// The `id` of the field's input, which its label points to.
    public var id: String { "field-" + name }

    /// The `id` of the element that holds the field's errors.
    public var errorID: String { id + "-error" }

    /// Whether the field cannot be left empty.
    public var isRequired: Bool { rules.contains(where: \.isRequired) }

    /// The messages of the rules `value` breaks, after trimming it. An empty field
    /// only breaks ``FieldRule/required``.
    public func errors(for value: String?) -> [String] {
        let value = (value ?? "").trimmingWhitespace
        return rules.filter { !$0.accepts(value) }.map(\.message)
    }
}

extension String {
    /// The string without whitespace at either end.
    var trimmingWhitespace: String {
        guard let start = firstIndex(where: { !$0.isWhitespace }),
            let end = lastIndex(where: { !$0.isWhitespace })
        else { return "" }
        return String(self[start...end])
    }
}
