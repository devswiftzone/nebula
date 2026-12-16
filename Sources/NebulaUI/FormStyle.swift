// Form styles: how a form's sections and fields are laid out. As with list
// styles, a style is a set of CSS rules for the form's generated class, which
// select the sections, rows and fields in it by their fixed classes: those of
// `Section` and of Nebula's `TextField`.

/// How a form's sections and fields look, for `formStyle(_:)`.
public struct FormStyle: Sendable, Hashable {
    private enum Kind: String, Sendable {
        case grouped, columns
    }

    private let kind: Kind

    /// Each `Section` in a rounded card, as in iOS settings: a row for each field
    /// or control, with its label at the leading edge and its value at the trailing
    /// one, and separators between rows. On narrow screens the labels go above the
    /// fields.
    public static let grouped = FormStyle(kind: .grouped)
    /// The labels in a column, aligned to the fields beside them, as in macOS
    /// settings. On narrow screens the labels go above the fields.
    public static let columns = FormStyle(kind: .columns)

    var className: String { HTMLAttribute.generatedClassName(for: "nebula-form|" + kind.rawValue) }

    /// The CSS of the style, for the form with class `className`.
    func rule(for className: String) -> String {
        let form = "." + className
        let secondaryLabel = Color.secondaryLabel.css
        let errors = "margin:0;padding:0;list-style:none;color:\(Color.red.css);font-size:13px"
        let narrow = "@media (max-width:639px){\(form) .nebula-field{grid-template-columns:minmax(0,1fr)}"
        var css =
            "\(form){display:flex;flex-direction:column;gap:24px}"
            + "\(form) .nebula-section{margin:0}"
            + "\(form) .nebula-section-rows{list-style:none;margin:0;padding:0}"
            + "\(form) .nebula-field{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,2fr);"
            + "align-items:center;gap:4px 16px}"
        switch kind {
        case .grouped:
            css +=
                "\(form) .nebula-section-header{margin:0;padding:0 16px 6px;font-size:13px;font-weight:400;"
                + "line-height:1.4;text-transform:uppercase;letter-spacing:.02em;color:\(secondaryLabel)}"
                + "\(form) .nebula-section-footer{padding:6px 16px 0;font-size:13px;line-height:1.4;color:\(secondaryLabel)}"
                + "\(form) .nebula-section-rows{background-color:\(Color.secondaryBackground.css);border-radius:12px;"
                + "overflow:hidden}"
                + "\(form) .nebula-row{position:relative;padding:11px 16px}"
                + "\(form) .nebula-row+.nebula-row::before{content:\"\";position:absolute;inset-block-start:0;"
                + "inset-inline:16px 0;border-block-start:1px solid \(Color.separator.css)}"
                + "\(form) .nebula-field>:is(input,textarea,select){width:100%;box-sizing:border-box;margin:0;"
                + "border:none;background:none;padding:0;font:inherit;color:inherit}"
                + "\(form) .nebula-field>.nebula-field-error{grid-column:1/-1;\(errors)}"
                // Nebula's controls: the label at the leading edge, the control at the trailing one.
                + "\(form) .nebula-row>label{display:flex !important;justify-content:space-between;width:100%}"
                + "\(form) .nebula-row>label:has(>input[type=checkbox]){flex-direction:row-reverse}"
                + "\(form) .nebula-row>:is([role=group],[role=switch]){display:flex !important;width:100%}"
                + "\(form) .nebula-row>:is([role=group],[role=switch])>:first-child{margin-inline-end:auto}"
                + "\(form) .nebula-row>button[type=submit]{display:block;width:100%;margin:0;padding:0;border:none;"
                + "background:none;font:inherit;color:\(Color.accentColor.css);cursor:pointer}"
                + narrow + "}"
        case .columns:
            css +=
                "\(form) .nebula-section-header{margin:0 0 10px;font-size:15px;font-weight:600}"
                + "\(form) .nebula-section-footer{margin-top:8px;font-size:13px;color:\(secondaryLabel)}"
                + "\(form) .nebula-section-rows{display:flex;flex-direction:column;gap:10px}"
                + "\(form) .nebula-field>label{text-align:end}"
                + "\(form) .nebula-field>.nebula-field-error{grid-column:2;\(errors)}"
                + narrow + "\(form) .nebula-field>label{text-align:start}"
                + "\(form) .nebula-field>.nebula-field-error{grid-column:1}}"
        }
        return css
    }
}

extension AttributedHTML {
    /// Lays out the form's sections and fields.
    ///
    /// ```swift
    /// Form {
    ///     Section("Profile") {
    ///         TextField(ProfileFields.name, validation)
    ///         Toggle("Newsletter", isOn: profile.newsletter, name: "newsletter")
    ///     }
    ///     Section(footer: "We never share your email.") {
    ///         Button("Save").type("submit")
    ///     }
    /// }
    /// .formStyle(.grouped)
    /// .onSubmit(saveProfile, target: .this)
    /// ```
    ///
    /// A submit button in a section of a grouped form is a full-width row in the
    /// tint. It works on any element, not only a `Form`. A field's own style, such as
    /// `textFieldStyle(.roundedBorder)`, wins over the form style.
    public func formStyle(_ style: FormStyle) -> Self {
        let className = style.className
        var copy = attribute("class", className)
        copy.attributes.set(.styleRule(className, style.rule(for: className)))
        return copy
    }
}
