# Interactions

Change a view on hover, and run server code when something happens.

## Hover

`hoverStyle` changes the style while the pointer is over the view. It is a CSS
rule, so it needs no JavaScript; see <doc:ConditionalStyles> for focus, pressed and
other states:

```swift
Button("Save")
    .background(.indigo)
    .hoverStyle { $0.background(.blue).scaleEffect(1.05) }
```

The change eases in and out, unless you pass `animated: false`. When the pointer
leaves, the view gets its own style back.

## Server actions

The event modifiers run a server action: a named piece of server code, made with
Nebula's `Action`. The action changes some state and sends the new HTML to every
open page through a live region, so the page that clicked updates like the rest:

```swift
extension LiveChannel {
    static let counter: LiveChannel = "counter"
}

let increment = Action("counter.increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }
}

struct Counter: HTML {
    var count: Int

    var body: some HTML {
        HStack {
            Span("\(count)").font(.title)
            Button("+1").onClick(increment)
        }
    }
}

// In the page: Live(.counter) { Counter(count: count) }, inside an element with .live()
// On the server:
app.serveLive()
app.serveActions(increment)
```

An action with an input gets it from the page:

```swift
let toggle = Action("todo.toggle", input: Int.self) { id, _ in /* … */ }

Input().type("checkbox").onChange(toggle, todo.id)
```

The events are `onClick`, `onDoubleClick`, `onHover` (also `onMouseEnter`),
`onMouseLeave`, `onChange` and `onSubmit`. For any other, pass a ``UIEvent`` to
`on(_:_:value:target:swap:basePath:)`, such as `.input(delay:)` or an htmx
trigger like `"keyup[key=='Enter']"`.

By default the response is not put in the page. For an action that answers with
HTML, such as a form with its errors, pass `target` and `swap`:

```swift
Form { /* fields */ }.onSubmit(saveNote, target: "#note")
```

An element runs one server action: a second event modifier replaces the first.
To do two things on one click, do both in one action.

The page sends the action's input, so a user can change it: check in the action
that the user may do what it asks. Nebula's article on server actions covers
security.
