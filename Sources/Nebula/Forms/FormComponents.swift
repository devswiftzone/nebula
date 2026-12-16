/// A form field with its label, input and errors.
///
/// It renders the input that matches the field's kind, with the attributes of its
/// rules, the value sent before (except for passwords), and its errors:
///
/// ```html
/// <div class="nebula-field">
///   <label for="field-email">Email</label>
///   <input type="email" id="field-email" name="email" required aria-invalid="true"
///          aria-describedby="field-email-error">
///   <ul id="field-email-error" class="nebula-field-error" role="alert"><li>…</li></ul>
/// </div>
/// ```
///
/// Style it with the fixed classes, or add your own with ``fieldClass(_:)``,
/// ``labelClass(_:)``, ``inputClass(_:)`` and ``errorClass(_:)``.
public struct TextField: HTML {
    /// The field to render.
    public var field: FormField
    /// The values and errors to show.
    public var validation: FormValidation

    private var classes = Classes()
    private var blurValidationURL: String?
    private var extraAttributes: [Part: [HTMLAttribute]] = [:]

    /// A part of the field, for ``attribute(_:_:on:)``.
    public enum Part: Hashable, Sendable {
        /// The element that holds the label, input and errors.
        case field
        /// The label.
        case label
        /// The input, or the `<textarea>`.
        case input
        /// The list of errors.
        case errors
    }

    private struct Classes {
        var field: String?
        var label: String?
        var input: String?
        var error: String?
    }

    /// Renders `field`, with the value and errors in `validation`.
    public init(_ field: FormField, _ validation: FormValidation = .empty) {
        self.field = field
        self.validation = validation
    }

    /// Adds CSS classes to the element that holds the label, input and errors.
    public func fieldClass(_ classes: String) -> Self {
        var copy = self
        copy.classes.field = classes
        return copy
    }

    /// Adds CSS classes to the label.
    public func labelClass(_ classes: String) -> Self {
        var copy = self
        copy.classes.label = classes
        return copy
    }

    /// Adds CSS classes to the input.
    public func inputClass(_ classes: String) -> Self {
        var copy = self
        copy.classes.input = classes
        return copy
    }

    /// Adds CSS classes to the list of errors.
    public func errorClass(_ classes: String) -> Self {
        var copy = self
        copy.classes.error = classes
        return copy
    }

    /// Sets an attribute on one part of the field. A `class` or `style` adds to the
    /// value already there.
    ///
    /// ```swift
    /// TextField(SignupForm.email).attribute("autocomplete", "email", on: .input)
    /// ```
    public func attribute(_ name: String, _ value: String? = nil, on part: Part) -> Self {
        var copy = self
        copy.extraAttributes[part, default: []].append(HTMLAttribute(name, value))
        return copy
    }

    /// Checks the field on the server when it loses focus, and shows its errors
    /// without sending the form.
    ///
    /// The input posts the form's values to `url`; answer with this field alone:
    ///
    /// ```swift
    /// app.post("signup", "validate") { req in
    ///     let validation = FormValidation(try await req.formValues(), fields: SignupForm.fields)
    ///     return HTMLResponse { TextField(SignupForm.email, validation) }
    /// }
    /// ```
    ///
    /// Each field that uses it needs its own URL, or a URL that says which field to send back.
    public func validateOnBlur(at url: String) -> Self {
        var copy = self
        copy.blurValidationURL = url
        return copy
    }

    private var errors: [String] { validation.errors(for: field) }

    private var inputAttributes: HTMLAttributes {
        var attributes = HTMLAttributes()
        attributes.set(HTMLAttribute("id", field.id))
        attributes.set(HTMLAttribute("name", field.name))
        for rule in field.rules {
            for attribute in rule.attributes {
                attributes.set(attribute)
            }
        }
        if let placeholder = field.placeholder {
            attributes.set(HTMLAttribute("placeholder", placeholder))
        }
        if !errors.isEmpty {
            attributes.set(HTMLAttribute("aria-invalid", "true"))
            attributes.set(HTMLAttribute("aria-describedby", field.errorID))
        }
        if let url = blurValidationURL {
            attributes.set(HTMLAttribute("hx-post", url))
            attributes.set(HTMLAttribute("hx-trigger", "blur changed"))
            attributes.set(HTMLAttribute("hx-target", "closest .nebula-field"))
            attributes.set(HTMLAttribute("hx-swap", "outerHTML"))
        }
        if let classes = classes.input {
            attributes.set(HTMLAttribute("class", classes))
        }
        for attribute in extraAttributes[.input] ?? [] {
            attributes.set(attribute)
        }
        return attributes
    }

    private func adding<Element: AttributedHTML>(_ part: Part, to element: Element) -> Element {
        var element = element
        for attribute in extraAttributes[part] ?? [] {
            element.attributes.set(attribute)
        }
        return element
    }

    public var body: some HTML {
        var container = Div {
            adding(.label, to: Label(field.label).for(field.id).class(classes.label ?? "", when: classes.label != nil))
            if field.kind == .textArea {
                Textarea(attributes: inputAttributes, content: Text(validation.value(for: field) ?? ""))
            } else {
                input
            }
            FieldErrors(field, validation).errorClass(classes.error).attributes(extraAttributes[.errors] ?? [])
        }
        .class("nebula-field")
        if let fieldClasses = classes.field {
            container = container.class(fieldClasses)
        }
        return adding(.field, to: container)
    }

    private var input: Input {
        var attributes = inputAttributes
        attributes.set(HTMLAttribute("type", field.kind.rawValue))
        if field.kind != .password, let value = validation.value(for: field) {
            attributes.set(HTMLAttribute("value", value))
        }
        return Input(attributes: attributes)
    }
}

/// The errors of a form field, as a list that screen readers announce.
///
/// ``TextField`` includes it. Use it on its own for inputs you build yourself, with
/// `aria-describedby` set to ``FormField/errorID``.
public struct FieldErrors: HTML {
    /// The field whose errors are shown.
    public var field: FormField
    /// The errors to show.
    public var validation: FormValidation
    private var classes: String?
    private var extraAttributes: [HTMLAttribute] = []

    /// Shows the errors of `field` in `validation`. Renders nothing when there are none.
    public init(_ field: FormField, _ validation: FormValidation) {
        self.field = field
        self.validation = validation
    }

    /// Adds CSS classes to the list.
    public func errorClass(_ classes: String?) -> Self {
        var copy = self
        copy.classes = classes
        return copy
    }

    public var body: some HTML {
        let errors = validation.errors(for: field)
        if !errors.isEmpty {
            Ul {
                ForEach(errors) { Li($0) }
            }
            .id(field.errorID)
            .class("nebula-field-error")
            .class(classes ?? "", when: classes != nil)
            .role("alert")
            .adding(extraAttributes)
        }
    }

    /// Adds attributes to the list, for ``TextField/attribute(_:_:on:)``.
    func attributes(_ attributes: [HTMLAttribute]) -> Self {
        var copy = self
        copy.extraAttributes += attributes
        return copy
    }
}

/// The `<meta>` tag that tells htmx to show responses with status 422.
///
/// htmx ignores error responses by default. With this, a form answered with 422
/// and its errors is swapped into the page like any other response.
/// ``NebulaScripts`` includes it; put it before ``HTMXScript`` if you use that alone.
public struct HTMXValidationErrorConfig: HTML, Sendable {
    /// The htmx configuration: htmx's default response handling, plus 422.
    public static let configuration =
        #"{"responseHandling":[{"code":"204","swap":false},{"code":"[23]..","swap":true},"#
        + #"{"code":"422","swap":true},{"code":"[45]..","swap":false,"error":true}]}"#

    /// Creates the tag.
    public init() {}

    public var body: some HTML {
        Meta().name("htmx-config").content(Self.configuration)
    }
}

extension AttributedHTML {
    fileprivate func adding(_ extra: [HTMLAttribute]) -> Self {
        var copy = self
        for attribute in extra {
            copy.attributes.set(attribute)
        }
        return copy
    }
}
