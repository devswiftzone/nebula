# Server actions

Run server code from an event in the page, by name, without writing a route.

## Overview

An ``Action`` is a named piece of server code. A page runs it with an event,
such as a click, and the action usually changes some state and sends the new
HTML to every open page with a ``LiveHub``. NebulaUI's event modifiers, such as
`.onClick(action)`, write the htmx attributes that run it.

```swift
let increment = Action("counter.increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }
}

let deleteTodo = Action("todo.delete", input: Int.self) { id, _ in
    let todos = await store.delete(id: id)
    await LiveHub.shared.send(.todos) { TodoList(todos: todos) }
}
```

## Serve the actions

Serve every action once, with `serveActions` from NebulaVapor or
NebulaHummingbird. Each is served at `/_nebula/actions/<name>`:

```swift
app.serveLive()
app.serveActions(increment, deleteTodo)
```

A name nobody serves answers 404. An input that does not convert to the
action's ``ActionInput`` type, such as `abc` for an `Int`, answers 400.

## Run them from a page

With NebulaUI:

```swift
Button("+1").onClick(increment)
Button("Delete").onClick(deleteTodo, todo.id)
```

Without NebulaUI, post to the action's path with htmx and send the input as
`value`:

```swift
Button("Delete")
    .hxPost(deleteTodo.path())
    .hxVals(["value": String(todo.id)])
    .hxSwap(.none)
```

## Answer with HTML

An action made with ``Action/init(responding:_:)`` returns an ``ActionResult``,
such as HTML for the element's target:

```swift
let preview = Action(responding: "note.preview") { context in
    .html { NotePreview(text: context.form["text"] ?? "") }
}
```

``ActionContext`` holds the values sent with the request, the fields of a form
included, and its htmx headers.

Anyone can post to a served action, as to any route: check permissions inside
the action.

## Topics

- ``Action``
- ``ActionInput``
- ``NoInput``
- ``ActionContext``
- ``ActionResult``
- ``ActionError``
- ``ServerAction``
- ``ActionRegistry``
