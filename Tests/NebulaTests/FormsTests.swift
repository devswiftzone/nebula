import Nebula
import Testing

private enum SignupForm {
    static let name = FormField("name", label: "Name", rules: [.required, .maxLength(10)])
    static let email = FormField("email", label: "Email", kind: .email, rules: [.required, .email()])
    static let password = FormField("password", label: "Password", kind: .password, rules: [.minLength(8)])
    static let bio = FormField("bio", label: "Bio", kind: .textArea, placeholder: "About you")
    static let fields = [name, email, password, bio]
}

@Suite struct FormsTests {
    @Test func rulesCheckValues() {
        #expect(!FieldRule.required.accepts(""))
        #expect(FieldRule.required.accepts("a"))
        #expect(FieldRule.minLength(3).accepts(""))  // only `required` rejects empty values
        #expect(!FieldRule.minLength(3).accepts("ab"))
        #expect(FieldRule.maxLength(3).accepts("abc"))
        #expect(!FieldRule.maxLength(3).accepts("abcd"))
        #expect(FieldRule.email().accepts("ada@example.com"))
        for invalid in ["ada", "@example.com", "ada@example", "ada@.com", "a da@example.com", "a@b@c.com"] {
            #expect(!FieldRule.email().accepts(invalid), "\(invalid)")
        }
        #expect(FieldRule.pattern("[A-Z]{3}[0-9]+", message: "").accepts("ABC12"))
        #expect(!FieldRule.pattern("[A-Z]{3}[0-9]+", message: "").accepts("ABC12x"))
        #expect(FieldRule.range(1...5).accepts("2.5"))
        #expect(!FieldRule.range(1...5).accepts("6"))
        #expect(!FieldRule.range(1...5).accepts("many"))
        #expect(FieldRule(message: "Even") { Int($0).map { $0 % 2 == 0 } ?? false }.accepts("4"))
    }

    @Test func rulesHaveMessagesAndAttributes() {
        #expect(FieldRule.minLength(8).message == "Enter at least 8 characters.")
        #expect(FieldRule.range(1...5).message == "Enter a number from 1 to 5.")
        #expect(FieldRule.required(message: "Needed").message == "Needed")
        #expect(FieldRule.range(0...2.5).attributes == [HTMLAttribute("min", "0"), HTMLAttribute("max", "2.5")])
    }

    @Test func validationTrimsAndCollectsErrors() {
        let validation = FormValidation(
            ["name": "  Ada  ", "email": "ada", "password": "short", "extra": " kept "],
            fields: SignupForm.fields
        )
        #expect(!validation.isValid)
        #expect(validation.value(for: SignupForm.name) == "Ada")
        #expect(validation.values["extra"] == " kept ")
        #expect(validation.errors(for: SignupForm.name).isEmpty)
        #expect(validation.errors(for: SignupForm.email) == ["Enter a valid email address."])
        #expect(validation.errors(for: SignupForm.password) == ["Enter at least 8 characters."])
        #expect(validation.errors(for: SignupForm.bio).isEmpty)

        let missing = FormValidation([:], fields: SignupForm.fields)
        #expect(missing.errors(for: SignupForm.name) == ["This field is required."])
        #expect(FormValidation(["name": "Ada", "email": "ada@example.com"], fields: SignupForm.fields).isValid)
        #expect(FormValidation.empty.isValid)
    }

    @Test func formValuesConvert() {
        let values: FormValues = ["count": "3", "name": "Ada"]
        #expect(values.value("count", as: Int.self) == 3)
        #expect(values.value("name", as: Int.self) == nil)
        #expect(values["missing"] == nil)
    }

    @Test func textFieldRendersAnEmptyField() {
        #expect(
            TextField(SignupForm.name).render()
                == #"<div class="nebula-field"><label for="field-name">Name</label>"#
                + #"<input id="field-name" name="name" required maxlength="10" type="text"></div>"#
        )
    }

    @Test func textFieldRendersValuesAndErrors() {
        let validation = FormValidation(["name": "<Ada & Bob>", "email": "nope"], fields: SignupForm.fields)
        let email = TextField(SignupForm.email, validation)
            .inputClass("input")
            .errorClass("error")
            .render()
        #expect(email.contains(#"type="email""#))
        #expect(email.contains(#"aria-invalid="true" aria-describedby="field-email-error""#))
        #expect(email.contains(#"value="nope""#))
        #expect(
            email.contains(
                #"<ul id="field-email-error" class="nebula-field-error error" role="alert"><li>Enter a valid email address.</li></ul>"#
            )
        )
        #expect(email.contains(#"class="input""#))

        let name = TextField(SignupForm.name, validation).render()
        #expect(name.contains(#"value="&lt;Ada &amp; Bob&gt;""#))
        #expect(name.contains("Enter at most 10 characters."))
        #expect(name.contains("aria-invalid"))
    }

    @Test func passwordsAreNotSentBack() {
        let validation = FormValidation(["password": "secret123"], fields: SignupForm.fields)
        #expect(!TextField(SignupForm.password, validation).render().contains("secret123"))
    }

    @Test func textAreasHoldTheirValue() {
        let validation = FormValidation(["bio": "Hi <there>"], fields: SignupForm.fields)
        #expect(
            TextField(SignupForm.bio, validation).render().contains(
                #"<textarea id="field-bio" name="bio" placeholder="About you">Hi &lt;there&gt;</textarea>"#
            )
        )
    }

    @Test func fieldsCanValidateOnBlur() {
        let html = TextField(SignupForm.email).validateOnBlur(at: "/signup/validate").render()
        #expect(
            html.contains(
                #"hx-post="/signup/validate" hx-trigger="blur changed" hx-target="closest .nebula-field" hx-swap="outerHTML""#
            )
        )
    }

    @Test func scriptsLetHTMXShowValidationErrors() {
        let scripts = NebulaScripts().render()
        #expect(scripts.hasPrefix(#"<meta name="htmx-config" content="{&quot;responseHandling&quot;"#))
        #expect(scripts.contains("&quot;422&quot;"))
        #expect(!NebulaScripts(swapsValidationErrors: false).render().contains("htmx-config"))
    }

    @Test func dateTimeAndColorKinds() {
        #expect(FormField.Kind.dateTimeLocal.rawValue == "datetime-local")
        #expect(TextField(FormField("when", label: "When", kind: .time)).render().contains(#"type="time""#))
        #expect(TextField(FormField("tint", label: "Tint", kind: .color)).render().contains(#"type="color""#))
    }

    @Test func textFieldsTakeAttributesOnEachPart() {
        let field = FormField("email", label: "Email", rules: [.required])
        let html = TextField(field, FormValidation(["email": ""], fields: [field]))
            .attribute("data-field", "1", on: .field)
            .attribute("class", "big", on: .label)
            .attribute("autocomplete", "email", on: .input)
            .attribute("data-errors", "1", on: .errors)
            .render()
        #expect(html.hasPrefix(#"<div class="nebula-field" data-field="1">"#))
        #expect(html.contains(#"<label for="field-email" class="big">"#))
        #expect(html.contains(#"autocomplete="email""#))
        #expect(html.contains(#"role="alert" data-errors="1""#))
    }
}
