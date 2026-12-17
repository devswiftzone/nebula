# Controls

Switches, sliders, steppers, pickers and progress bars, driven by server actions.

## Overview

A control shows the value the server gives it. When the user changes it, the
control runs a server action with the **new** value, and the action sends the
new HTML back, usually to every open page through a live region. The server
stays the only owner of the state, and the page needs no JavaScript of yours:

```swift
let setNotifications = Action("settings.notifications", input: Bool.self) { isOn, _ in
    let settings = await store.update { $0.notifications = isOn }
    await LiveHub.shared.send(.settings) { SettingsView(settings: settings) }
}

struct SettingsView: HTML {
    var settings: Settings

    var body: some HTML {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Notifications", isOn: settings.notifications, action: setNotifications)
            Slider("Volume", value: settings.volume, in: 0...100, step: 5, action: setVolume)
            Stepper("Text size", value: settings.fontSize, in: 12...24, step: 2, action: setFontSize)
            Picker("Theme", selection: settings.theme, options: [
                PickerOption("Light", value: "light"),
                PickerOption("Dark", value: "dark"),
            ], action: setTheme)
            .pickerStyle(.segmented)
        }
    }
}
```

The page sends the value, so a user can send any value: check it in the action,
as you would any request data. A ``Stepper`` sends the next value within its
range, but nothing stops a user from posting another.

## In a form

Give a control a `name` instead of an action, and it is a plain input in a
`Form`, sent with the other fields: ``Toggle`` is a checkbox sent as `true` when
on, ``Slider`` a range input, ``Stepper`` a number input, and ``Picker`` a
`<select>` or radio buttons.

```swift
Form {
    Toggle("Remember me", isOn: false, name: "remember")
    Picker("Size", selection: nil, options: sizes, name: "size").pickerStyle(.radioGroup)
}
```

## Dates and long text

``DatePicker`` picks a date, a time, or both, as text: `yyyy-mm-dd`, `hh:mm`,
or `yyyy-mm-ddThh:mm`. With an action it runs it when the value changes; with
a `name` it is a date input in a form, with the rules and validation of its
field:

```swift
DatePicker("Reminder", selection: settings.reminder, action: setReminder)
    .datePickerStyle(.dateTime)

DatePicker("Born", name: "born", rules: [.required], validation: validation)
    .range("1900-01-01"..."2026-12-31")
```

``TextEditor`` edits several lines of text, as a `<textarea>` in a form.
`rows(_:)` sets how many lines it shows at once:

```swift
TextEditor("Bio", text: profile.bio, name: "bio", rules: [.maxLength(200)], validation: validation)
    .rows(4)
```

Both take `disabled()` and `textFieldStyle(_:)`, and without a style of their
own they follow the form style around them, such as `formStyle(.grouped)`.

## More controls

- ``ProgressView`` shows how far a task has come, or, with no value, that one is
  under way.
- ``DisclosureGroup`` shows and hides content, with `<details>`.
- ``Menu`` opens a list of buttons, with Alpine.js.
- `buttonStyle(_:)` styles buttons and links: ``ButtonStyle/bordered``,
  ``ButtonStyle/borderedProminent``, ``ButtonStyle/borderless`` and
  ``ButtonStyle/plain``.
- `textFieldStyle(_:)` styles Nebula's `TextField`, and `inputStyle`,
  `labelStyle`, `fieldStyle` and `errorStyle` style each part.

## Tint

Controls and button styles use the tint, blue unless you set one. `tint(_:)` sets
it for a view and everything inside it, and ``Color/accentColor`` reads it:

```swift
SettingsView(settings: settings).tint(.indigo)
```
