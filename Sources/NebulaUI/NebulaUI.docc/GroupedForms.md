# Grouped forms

Lay out a form's fields in sections, as in iOS or macOS settings.

## Sections and rows

``FormStyle/grouped`` puts each `Section` of a form in a rounded card, with a row
for each field or control: the label at the leading edge, the value at the
trailing one, and separators between rows.

```swift
Form {
    Section("Profile") {
        TextField(ProfileFields.name, validation)
        TextField(ProfileFields.email, validation)
    }
    Section("Preferences", footer: "We send at most one email a month.") {
        Toggle("Newsletter", isOn: profile.newsletter, name: "newsletter")
        Picker("Language", selection: profile.language, options: languages, name: "language")
            .pickerStyle(.menu)
        Stepper("Items per page", value: profile.itemsPerPage, in: 5...50, step: 5, name: "itemsPerPage")
    }
    Section("") {
        Button("Save").type("submit")
    }
}
.formStyle(.grouped)
.onSubmit(saveProfile, target: .this)
```

``FormStyle/columns`` puts the labels in a column aligned to the fields beside
them, as in macOS. With either style, the labels go above the fields on narrow
screens.

The styles are CSS rules for the form's generated class. They lay out Nebula's
`TextField` through its fixed classes, and the controls in name mode, so the
fields need no styling of their own; a field's own style, such as
`textFieldStyle(.roundedBorder)`, wins. In a grouped form, a submit button in a
section is a full-width row in the tint.

## Sending the form

Run an action when the form is sent, and answer with the form: with its errors
and status 422, or with what changed. ``NebulaScripts`` tells htmx to show 422
responses.

```swift
let saveProfile = Action(responding: "profile.save") { context in
    let validation = FormValidation(context.form, fields: ProfileFields.all)
    let profile = Profile(validation)
    guard validation.isValid else {
        return .html(status: 422) { ProfileForm(profile: profile, validation: validation) }
    }
    await store.save(profile)
    return .html { ProfileForm(profile: profile, validation: validation, isSaved: true) }
}
```

A checkbox that is not ticked is not sent, so read a missing `Toggle` value as off.

## Topics

- ``FormStyle``
