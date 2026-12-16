/// The result of checking submitted values against a form's fields.
///
/// ```swift
/// app.post("signup") { req in
///     let validation = FormValidation(try await req.formValues(), fields: SignupForm.fields)
///     guard validation.isValid else {
///         return HTMLResponse(status: .unprocessableEntity) { SignupFormView(validation) }
///     }
///     // use validation.value(for: SignupForm.email)
/// }
/// ```
///
/// Answer with status 422 when the form is invalid: ``NebulaScripts`` tells htmx to
/// show 422 responses, so the form comes back with its errors.
public struct FormValidation: Sendable {
    /// The submitted values. The values of the checked fields are trimmed.
    public let values: FormValues
    /// The error messages, by field name. Fields without errors are left out.
    public let errors: [String: [String]]

    /// Checks `values` against the rules of `fields`.
    public init(_ values: FormValues, fields: [FormField]) {
        var values = values
        var errors: [String: [String]] = [:]
        for field in fields {
            let value = values[field.name].map(\.trimmingWhitespace)
            if value != nil {
                values[field.name] = value
            }
            let messages = field.errors(for: value)
            if !messages.isEmpty {
                errors[field.name] = messages
            }
        }
        self.values = values
        self.errors = errors
    }

    /// A form that was not sent yet: no values and no errors.
    public static let empty = FormValidation(FormValues(), fields: [])

    /// Whether every field follows its rules.
    public var isValid: Bool { errors.isEmpty }

    /// The error messages of `field`.
    public func errors(for field: FormField) -> [String] {
        errors[field.name] ?? []
    }

    /// The submitted value of `field`, trimmed.
    public func value(for field: FormField) -> String? {
        values[field.name]
    }
}
