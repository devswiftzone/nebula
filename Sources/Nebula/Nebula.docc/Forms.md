# Forms and validation

Declare a form's fields once, and check them in the browser and on the server.

## Overview

A ``FormField`` holds a field's name, label, kind and ``FieldRule``s. The same
field renders the input, with the HTML attributes that make the browser check
the rules before the form is sent, and checks the submitted value on the server,
where it cannot be skipped.

## Declare the fields

```swift
enum SignupForm {
    static let name = FormField("name", label: "Name", rules: [.required, .maxLength(80)])
    static let email = FormField(
        "email", label: "Email", kind: .email,
        rules: [.required, .email()]
    )
    static let age = FormField("age", label: "Age", kind: .number, rules: [.range(13...120)])

    static let fields = [name, email, age]
}
```

Rules other than ``FieldRule/required`` accept an empty value, so an optional
field is checked only when it is filled in. Every rule takes your own `message:`;
``FieldRule/init(message:attributes:isValid:)`` makes a rule of your own.

## Render the form

``TextField`` renders a field's label, input and errors. Give it a
``FormValidation`` to show the values and errors of a form that was sent:

```swift
struct SignupFormView: HTML {
    var validation: FormValidation = .empty

    var body: some HTML {
        Form {
            TextField(SignupForm.name, validation)
            TextField(SignupForm.email, validation)
            TextField(SignupForm.age, validation)
            Button("Sign up").type("submit")
        }
        .id("signup")
        .hxPost("/signup")
        .hxSwap(.outerHTML)
    }
}
```

An invalid field gets `aria-invalid` and `aria-describedby`, and its errors are
announced by screen readers. Passwords are never sent back to the page. Style the
fixed classes `nebula-field` and `nebula-field-error`, or add your own with
``TextField/inputClass(_:)`` and the other class modifiers.

## Check it on the server

Read the submitted values, check them, and answer with status 422 and the form
when they are invalid:

```swift
app.post("signup") { req in
    let validation = FormValidation(try await req.formValues(), fields: SignupForm.fields)
    guard validation.isValid else {
        return HTMLResponse(status: .unprocessableEntity) { SignupFormView(validation: validation) }
    }
    let email = validation.value(for: SignupForm.email)!
    // …
    return HTMLResponse { Welcome() }
}
```

With NebulaHummingbird, read the values with `try await request.formValues()`.
Values are trimmed before they are checked.

htmx ignores error responses by default. ``NebulaScripts`` includes
``HTMXValidationErrorConfig``, which tells htmx to show 422 responses, so the form
comes back with its errors in place. When the invalid form should go somewhere
other than the request's target, set it with
`HXResponse().retarget("#signup").reswap(.outerHTML)`.

## Check a field as it is filled in

``TextField/validateOnBlur(at:)`` checks a field on the server when it loses
focus, before the form is sent. Answer with the field alone:

```swift
TextField(SignupForm.email, validation).validateOnBlur(at: "/signup/email")

app.post("signup", "email") { req in
    let validation = FormValidation(try await req.formValues(), fields: [SignupForm.email])
    return HTMLResponse { TextField(SignupForm.email, validation).validateOnBlur(at: "/signup/email") }
}
```

## Topics

- ``FormField``
- ``FieldRule``
- ``FormValidation``
- ``FormValues``
- ``TextField``
- ``FieldErrors``
- ``HTMXValidationErrorConfig``
