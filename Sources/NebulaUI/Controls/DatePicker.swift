/// What a ``DatePicker`` picks.
public enum DatePickerStyle: Sendable, Hashable {
    /// A date, as `yyyy-mm-dd`, picked from a calendar.
    case date
    /// A time of day, as `hh:mm`.
    case time
    /// A date and time without a time zone, as `yyyy-mm-ddThh:mm`.
    case dateTime

    var kind: FormField.Kind {
        switch self {
        case .date: .date
        case .time: .time
        case .dateTime: .dateTimeLocal
        }
    }
}

/// A control that picks a date or a time.
///
/// With an action, picking a value runs it with the value, sent as text under
/// `value`, as with ``Picker``:
///
/// ```swift
/// DatePicker("Reminder", selection: settings.reminder, action: setReminder)
///     .datePickerStyle(.dateTime)
/// ```
///
/// With a `name`, it is a date input in a form, with the rules of its field and
/// the value and errors of its validation, as Nebula's `TextField`:
///
/// ```swift
/// DatePicker("Born", name: "born", rules: [.required], validation: validation)
///     .range("1900-01-01"..."2026-12-31")
/// ```
///
/// Values are strings, not dates: `yyyy-mm-dd` for ``DatePickerStyle/date``,
/// `hh:mm` for ``DatePickerStyle/time``, and `yyyy-mm-ddThh:mm` for
/// ``DatePickerStyle/dateTime``.
public struct DatePicker: HTML, Sendable {
    /// The label.
    public var title: String
    /// The chosen value, if any, in the format of its style.
    public var selection: String?
    private var action: Action<String>?
    private var name: String
    private var rules: [FieldRule]
    private var validation: FormValidation
    private var style: DatePickerStyle = .date
    private var bounds: ClosedRange<String>?
    private var isDisabled = false
    private var fieldStyle: TextFieldStyle?

    /// A picker that runs `action` with the value picked, sent under `value`.
    public init(_ title: String, selection: String, action: Action<String>) {
        self.title = title
        self.selection = selection
        self.action = action
        self.name = "value"
        self.rules = []
        self.validation = .empty
    }

    /// A date input in a form, sent under `name`, checked with `rules`, showing
    /// the value and errors of `validation`.
    public init(
        _ title: String,
        selection: String? = nil,
        name: String,
        rules: [FieldRule] = [],
        validation: FormValidation = .empty
    ) {
        self.title = title
        self.selection = selection
        self.name = name
        self.rules = rules
        self.validation = validation
    }

    /// Sets what it picks: a date, a time, or both.
    public func datePickerStyle(_ style: DatePickerStyle) -> Self {
        var copy = self
        copy.style = style
        return copy
    }

    /// Limits the values it can take, as the `min` and `max` of the input, written
    /// in the format of its style.
    ///
    /// ```swift
    /// DatePicker("Born", name: "born").range("1900-01-01"..."2026-12-31")
    /// ```
    public func range(_ bounds: ClosedRange<String>) -> Self {
        var copy = self
        copy.bounds = bounds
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
        let field = FormField(name, label: title, kind: style.kind, rules: rules)
        var textField = TextField(field, shownValidation(for: field))
        if let bounds {
            textField = textField.attribute("min", bounds.lowerBound, on: .input)
                .attribute("max", bounds.upperBound, on: .input)
        }
        if isDisabled {
            textField = textField.attribute("disabled", on: .input)
        }
        if let action {
            // As `on(.change, action)`: the input posts its own value under `name`.
            textField = textField.attribute("hx-post", action.path(), on: .input)
                .attribute("hx-trigger", "change", on: .input)
                .attribute("hx-swap", "none", on: .input)
        }
        if let fieldStyle {
            textField = textField.textFieldStyle(fieldStyle)
        }
        return textField
    }

    /// The validation to show: the one sent back from the server wins; otherwise
    /// the selection, unchecked, so a fresh form shows no errors.
    private func shownValidation(for field: FormField) -> FormValidation {
        if validation.value(for: field) != nil || !validation.errors(for: field).isEmpty {
            return validation
        }
        guard let selection else { return validation }
        return FormValidation([name: selection], fields: [])
    }
}
