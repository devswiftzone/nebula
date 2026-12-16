# Modals and navigation

Present sheets and alerts, ask before running a server action, and move between
pages without reloading them.

## Sheets and alerts

A sheet or an alert is a `<dialog>`, open while a client state is true. The
browser keeps focus inside it, makes the rest of the page inert and closes it with
Escape; a click outside closes it too. It needs Alpine.js, which `NebulaScripts` loads.

```swift
VStack {
    Button("New note").presents("composing")
}
.sheet(isPresented: "composing") {
    NoteForm()
    Button("Done").sets("composing", to: false)
}
.clientState("composing", false)
```

Declare the state with `clientState` on the view or one around it, and open the
modal with `presents(_:)`, which sets the state to true.

`alert(_:isPresented:message:actions:)` shows a title, a message and buttons, with
a Cancel button; any button closes it.

## Confirming an action

`confirmationDialog` asks before running a server action, and runs it with the
confirm button:

```swift
Button("Clear done").presents("confirmClear")
    .confirmationDialog(
        "Clear the done items?",
        isPresented: "confirmClear",
        message: "Every open page loses them too.",
        confirm: "Clear",
        role: .destructive,
        action: clearDone
    )
```

A ``ButtonRole/destructive`` button is red.

## Navigation

A ``NavigationLink`` fetches the next page with htmx and swaps the
``NavigationStack`` on screen for the one in that page. It pushes the URL, so Back,
Forward, reloads and shared links work, and the page takes the new page's title.
Without JavaScript it is a plain link.

```swift
Document(title: "Notes") { NebulaScripts(); UIStyles() } body: {
    NavigationStack {
        Nav {
            NavigationLink("Notes", destination: "/notes").current(page == .notes)
            NavigationLink("Settings", destination: "/settings").current(page == .settings)
        }
        content
    }
}
```

The server answers a link as it answers any visit, with the whole page. Every page
has a stack with the same `id`. Links inside the stack are replaced with it, so
`current(_:)` stays right; style the current link with `style(when: .current)`.
While the next page loads, the stack dims.

Keep a live connection, `.live()`, outside the stack, so it stays open from page
to page.

## Topics

- ``ModalPresentation``
- ``AlertContent``
- ``ButtonRole``
- ``NavigationStack``
- ``NavigationLink``
