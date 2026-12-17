import Testing

@testable import NebulaUI

private let setDate = Action("date.set", input: String.self) { _, _ in }

@Suite struct DatePickerTextEditorTests {
    @Test func datePickersRenderTheirKind() {
        #expect(
            DatePicker("Born", selection: "2026-02-14", name: "born").render()
                == #"<div class="nebula-field"><label for="field-born">Born</label>"#
                + #"<input id="field-born" name="born" type="date" value="2026-02-14"></div>"#
        )
        #expect(
            DatePicker("Alarm", selection: "07:30", name: "alarm").datePickerStyle(.time).render()
                == #"<div class="nebula-field"><label for="field-alarm">Alarm</label>"#
                + #"<input id="field-alarm" name="alarm" type="time" value="07:30"></div>"#
        )
        #expect(
            DatePicker("Starts", selection: "2026-02-14T09:00", name: "starts").datePickerStyle(.dateTime).render()
                == #"<div class="nebula-field"><label for="field-starts">Starts</label>"#
                + #"<input id="field-starts" name="starts" type="datetime-local" value="2026-02-14T09:00"></div>"#
        )
        // No selection: no value attribute.
        #expect(
            DatePicker("Born", selection: nil, name: "born").render()
                == #"<div class="nebula-field"><label for="field-born">Born</label>"#
                + #"<input id="field-born" name="born" type="date"></div>"#
        )
    }

    @Test func datePickersRunTheirActionOnChange() {
        let html = DatePicker("Reminder", selection: "2026-02-14", action: setDate).render()
        // As Picker: the input's own value travels under `value`, so no hx-vals is needed.
        #expect(
            html.contains(
                #"<input id="field-value" name="value" hx-post="/_nebula/actions/date.set" "#
                    + #"hx-trigger="change" hx-swap="none" type="date" value="2026-02-14">"#
            )
        )
        #expect(!html.contains("hx-vals"))
        #expect(html.contains(#"<label for="field-value">Reminder</label>"#))
    }

    @Test func datePickersTakeBoundsAndDisable() {
        let html = DatePicker("Born", selection: "2026-02-14", name: "born")
            .range("2026-01-01"..."2026-12-31").disabled().render()
        #expect(
            html.contains(
                #"<input id="field-born" name="born" min="2026-01-01" max="2026-12-31" disabled "#
                    + #"type="date" value="2026-02-14">"#
            )
        )
        #expect(!DatePicker("Born", name: "born").render().contains("min="))
    }

    @Test func datePickersShowValidationErrors() {
        let rules: [FieldRule] = [.required(message: "Pick a date.")]
        let field = FormField("born", label: "Born", kind: .date, rules: rules)
        let validation = FormValidation(["born": ""], fields: [field])
        // The validation sent back wins over the selection.
        let html = DatePicker("Born", selection: "2026-02-14", name: "born", rules: rules, validation: validation)
            .render()
        #expect(
            html.contains(
                #"<input id="field-born" name="born" required aria-invalid="true" "#
                    + #"aria-describedby="field-born-error" type="date" value="">"#
            )
        )
        #expect(
            html.contains(
                #"<ul id="field-born-error" class="nebula-field-error" role="alert"><li>Pick a date.</li></ul>"#
            )
        )
        // A fresh form shows no errors, even with rules.
        #expect(!DatePicker("Born", name: "born", rules: rules).render().contains("aria-invalid"))
    }

    @Test func datePickersKeepFormStylesWorking() {
        let html = Form { DatePicker("Born", name: "born") }.formStyle(.grouped).render()
        let className = FormStyle.grouped.className
        #expect(html.contains(#"<form class="\#(className)">"#))
        // No inline style of its own, so the form style lays the field out.
        #expect(html.contains(#"<div class="nebula-field"><label for="field-born">Born</label>"#))
        #expect(html.contains(".\(className) .nebula-field{display:grid"))

        let styled = DatePicker("Born", name: "born").textFieldStyle(.roundedBorder).render()
        #expect(
            styled.hasPrefix(#"<div class="nebula-field" style="display: flex; flex-direction: column; gap: 4px">"#)
        )
    }

    @Test func textEditorsAreTextareas() {
        #expect(
            TextEditor("Bio", text: "Hi <there>", name: "bio").render()
                == #"<div class="nebula-field"><label for="field-bio">Bio</label>"#
                + #"<textarea id="field-bio" name="bio">Hi &lt;there&gt;</textarea></div>"#
        )
        #expect(
            TextEditor("Bio", name: "bio").rows(4).disabled().render()
                == #"<div class="nebula-field"><label for="field-bio">Bio</label>"#
                + #"<textarea id="field-bio" name="bio" rows="4" disabled></textarea></div>"#
        )
        #expect(!TextEditor("Bio", name: "bio").render().contains("hx-post"))
    }

    @Test func textEditorsShowValidationErrors() {
        let rules: [FieldRule] = [.required(message: "Write a bio."), .maxLength(5)]
        let field = FormField("bio", label: "Bio", kind: .textArea, rules: rules)
        let validation = FormValidation(["bio": "too long"], fields: [field])
        let html = TextEditor("Bio", name: "bio", rules: rules, validation: validation).render()
        #expect(
            html.contains(
                #"<textarea id="field-bio" name="bio" required maxlength="5" aria-invalid="true" "#
                    + #"aria-describedby="field-bio-error">too long</textarea>"#
            )
        )
        #expect(
            html.contains(
                #"<ul id="field-bio-error" class="nebula-field-error" role="alert">"#
                    + #"<li>Enter at most 5 characters.</li></ul>"#
            )
        )
        // A fresh form shows the text without checking it.
        let fresh = TextEditor("Bio", text: "too long", name: "bio", rules: rules).render()
        #expect(fresh.contains(">too long</textarea>") && !fresh.contains("aria-invalid"))
    }

    @Test func textEditorsTakeFieldStyles() {
        let html = TextEditor("Bio", name: "bio").textFieldStyle(.roundedBorder).render()
        #expect(html.hasPrefix(#"<div class="nebula-field" style="display: flex; flex-direction: column; gap: 4px">"#))
        #expect(html.contains(#"<label for="field-bio" style="font-weight: 500">Bio</label>"#))
    }
}
