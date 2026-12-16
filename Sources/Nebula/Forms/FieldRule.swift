/// A rule a form field's value must follow.
///
/// A rule works in two places: in the browser, as the HTML attribute that checks
/// it before the form is sent (such as `required` or `maxlength`), and on the
/// server, where ``FormValidation`` checks it again and reports its message.
///
/// Rules other than ``required`` accept an empty value; add ``required`` too when
/// the field cannot be left empty.
public struct FieldRule: Sendable {
    /// The message shown when the value breaks the rule.
    public let message: String
    /// The HTML attributes that make the browser check the rule too.
    public let attributes: [HTMLAttribute]
    /// Whether this rule makes the field required.
    public let isRequired: Bool
    private let isValid: @Sendable (String) -> Bool

    /// Creates a rule from a check on the trimmed, non-empty value.
    ///
    /// - Parameters:
    ///   - message: The message shown when `isValid` returns `false`.
    ///   - attributes: HTML attributes that make the browser check it too, if any.
    ///   - isValid: Whether a value follows the rule.
    public init(
        message: String,
        attributes: [HTMLAttribute] = [],
        isValid: @escaping @Sendable (String) -> Bool
    ) {
        self.init(message: message, attributes: attributes, isRequired: false, isValid: isValid)
    }

    private init(
        message: String,
        attributes: [HTMLAttribute],
        isRequired: Bool,
        isValid: @escaping @Sendable (String) -> Bool
    ) {
        self.message = message
        self.attributes = attributes
        self.isRequired = isRequired
        self.isValid = isValid
    }

    /// Whether `value`, already trimmed, follows the rule.
    public func accepts(_ value: String) -> Bool {
        if value.isEmpty {
            return !isRequired
        }
        return isValid(value)
    }

    /// The field cannot be left empty.
    public static let required = required(message: "This field is required.")

    /// The field cannot be left empty, with your own message.
    public static func required(message: String) -> FieldRule {
        FieldRule(message: message, attributes: [HTMLAttribute("required")], isRequired: true) { _ in true }
    }

    /// The value has at least `length` characters.
    public static func minLength(_ length: Int, message: String? = nil) -> FieldRule {
        FieldRule(
            message: message ?? "Enter at least \(length) characters.",
            attributes: [HTMLAttribute("minlength", String(length))]
        ) { $0.count >= length }
    }

    /// The value has at most `length` characters.
    public static func maxLength(_ length: Int, message: String? = nil) -> FieldRule {
        FieldRule(
            message: message ?? "Enter at most \(length) characters.",
            attributes: [HTMLAttribute("maxlength", String(length))]
        ) { $0.count <= length }
    }

    /// The value looks like an email address: one `@`, with a dot in the part after it.
    ///
    /// Give the field the ``FormField/Kind/email`` kind too, so browsers check it
    /// and phones show an email keyboard.
    public static func email(message: String = "Enter a valid email address.") -> FieldRule {
        FieldRule(message: message) { value in
            let parts = value.split(separator: "@", omittingEmptySubsequences: false)
            guard parts.count == 2, !parts[0].isEmpty, !value.contains(where: \.isWhitespace) else {
                return false
            }
            let domain = parts[1]
            return domain.contains(".") && domain.first != "." && domain.last != "."
        }
    }

    /// The whole value matches the regular expression `pattern`.
    ///
    /// The browser checks the same pattern through the `pattern` attribute, so use
    /// syntax that Swift and JavaScript read alike, such as `[A-Z]{3}[0-9]+`.
    public static func pattern(_ pattern: String, message: String) -> FieldRule {
        FieldRule(message: message, attributes: [HTMLAttribute("pattern", pattern)]) { value in
            guard let regex = try? Regex(pattern) else { return false }
            return (try? regex.wholeMatch(in: value)) != nil
        }
    }

    /// The value is a number between `range.lowerBound` and `range.upperBound`.
    ///
    /// Give the field the ``FormField/Kind/number`` kind too.
    public static func range(_ range: ClosedRange<Double>, message: String? = nil) -> FieldRule {
        FieldRule(
            message: message ?? "Enter a number from \(number(range.lowerBound)) to \(number(range.upperBound)).",
            attributes: [
                HTMLAttribute("min", number(range.lowerBound)),
                HTMLAttribute("max", number(range.upperBound)),
            ]
        ) { value in
            Double(value).map(range.contains) ?? false
        }
    }

    /// Writes `value` without a trailing `.0`, as people write whole numbers.
    private static func number(_ value: Double) -> String {
        let text = String(value)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }
}
