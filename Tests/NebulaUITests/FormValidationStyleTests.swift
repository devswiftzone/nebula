import Testing

@testable import NebulaUI

/// S3: Nebula's form validation (`TextField`/`FieldErrors`) renders correctly under
/// both `formStyle` layouts: the errors are styled by the form's generated class,
/// keep the grid flow of each style, and stay announced to screen readers.
@Suite struct FormValidationStyleTests {
    private let email = FormField(
        "email", label: "Email", kind: .email, placeholder: "ada@example.com",
        rules: [.required(message: "Write your email."), .email()]
    )

    private var invalid: FormValidation { FormValidation(["email": "not-an-email"], fields: [email]) }

    private func form(_ style: FormStyle, _ validation: FormValidation) -> String {
        Form {
            Section("Profile") { TextField(email, validation) }
        }
        .formStyle(style)
        .render()
    }

    /// The errors of an invalid field are announced the same way under either style:
    /// the input is `aria-invalid` and described by the error list, which is an alert.
    private func expectAnnounced(_ html: String) {
        #expect(html.contains(#"aria-invalid="true""#))
        #expect(html.contains(#"aria-describedby="\#(email.errorID)""#))
        #expect(html.contains(#"<ul id="\#(email.errorID)" class="nebula-field-error" role="alert">"#))
        #expect(!html.contains(#"role="list" class="nebula-field-error""#))
    }

    @Test func groupedErrorsSpanTheRow() {
        let html = form(.grouped, invalid)
        let className = FormStyle.grouped.className
        expectAnnounced(html)
        #expect(html.contains("<li>Enter a valid email address.</li>"))

        // The errors are styled by the form's generated class, span both grid
        // columns (so they never squeeze the label or the input), and look like
        // the error list of `TextFieldStyle`: no list chrome, red, footnote size.
        let rule = ".\(className) .nebula-field>.nebula-field-error{"
        #expect(html.contains(rule + "grid-column:1/-1;"))
        #expect(html.contains(rule + "grid-column:1/-1;margin:0;padding:0;list-style:none;"))
        #expect(html.contains("color:\(Color.red.css);font-size:13px}"))

        // The field keeps the two-column grid; the errors add a row of their own.
        #expect(
            html.contains(
                ".\(className) .nebula-field{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,2fr);"))
        // Dark mode: the card the errors sit on adapts, as the other style rules do.
        #expect(html.contains(".\(className) .nebula-section-rows{background-color:light-dark("))
    }

    @Test func columnsErrorsStayInTheInputColumn() {
        let html = form(.columns, invalid)
        let className = FormStyle.columns.className
        expectAnnounced(html)

        // Wide: the errors go under the input (column 2), leaving the label
        // column untouched. Narrow: one column, errors under the input again.
        let rule = ".\(className) .nebula-field>.nebula-field-error{"
        #expect(html.contains(rule + "grid-column:2;"))
        #expect(html.contains(rule + "grid-column:2;margin:0;padding:0;list-style:none;"))
        #expect(html.contains("color:\(Color.red.css);font-size:13px}"))
        #expect(
            html.contains(
                "@media (max-width:639px){.\(className) .nebula-field{grid-template-columns:minmax(0,1fr)}"
                    + ".\(className) .nebula-field>label{text-align:start}"
                    + ".\(className) .nebula-field>.nebula-field-error{grid-column:1}}"
            ))
        #expect(html.contains(".\(className) .nebula-field>label{text-align:end}"))
    }

    /// The two worlds agree: the form style's error list and `TextFieldStyle`'s
    /// error list use the same red and the same footnote size, in light and dark.
    @Test func errorColorsMatchTextFieldStyles() {
        let textFieldErrors = TextFieldStyle.plain.errors.css
        #expect(textFieldErrors.contains(Color.red.css))
        #expect(textFieldErrors.contains("13px"))
        for style in [FormStyle.grouped, .columns] {
            let rule = style.rule(for: "f")
            #expect(rule.contains("color:\(Color.red.css);font-size:13px"))
        }
    }

    /// A valid form renders no error list and no invalid attributes; the 422
    /// response that swaps the form back in keeps working.
    @Test func validFormsAndHTMXConfigUnchanged() {
        let valid = FormValidation(["email": "ada@example.com"], fields: [email])
        for style in [FormStyle.grouped, .columns] {
            let html = form(style, valid)
            #expect(!html.contains("nebula-field-error\""))
            #expect(!html.contains("aria-invalid"))
            #expect(!html.contains("aria-describedby"))
        }
        #expect(
            HTMXValidationErrorConfig().render()
                == #"<meta name="htmx-config" content="{&quot;responseHandling&quot;:[{&quot;code&quot;:&quot;204&quot;,"#
                + #"&quot;swap&quot;:false},{&quot;code&quot;:&quot;[23]..&quot;,&quot;swap&quot;:true},"#
                + #"{&quot;code&quot;:&quot;422&quot;,&quot;swap&quot;:true},{&quot;code&quot;:&quot;[45]..&quot;,"#
                + #"&quot;swap&quot;:false,&quot;error&quot;:true}]}">"#
        )
    }
}
