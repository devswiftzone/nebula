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

## Security

A served action is a route like any other, and the same rules apply.

- **Serve the site over HTTPS.** The input and the form travel in the body of a
  POST, readable on the network without TLS, as with any form.
- **The input is not secret, and a user can change it.** It is in the page, so
  anyone can post `value=8` where the page sent `value=7`. Check that the user
  may do what it asks with `authorize:`, or in the action, with the server's
  request in the context.
- **Declare who may run an action** with `authorize:`. It receives the same
  ``ActionContext`` as the action, so it reads the signed-in user from the
  server's request. It runs at dispatch, after the `HX-Request` check below and
  before the input converts or the action runs. Return `false`, or throw, to
  refuse: the request answers 403 and nothing changes. By default every request
  is allowed.

  ```swift
  // NebulaVapor
  let deleteTodo = Action("todo.delete", input: Int.self) { id, context in
      let todos = await store.delete(id: id)
      await LiveHub.shared.send(.todos) { TodoList(todos: todos) }
  } authorize: { context in
      let user = try context.request.auth.require(User.self)
      guard let id = context.form["value"].flatMap(Int.init) else { return false }
      return try await Todo.find(id, on: context.request.db)?.$owner.id == user.id
  }
  ```

  In NebulaHummingbird, read the signed-in user from the router's request
  context:

  ```swift
  // NebulaHummingbird
  let deleteTodo = Action("todo.delete", input: Int.self) { id, context in
      // …
  } authorize: { context in
      context.requestContext(as: AppRequestContext.self)?.identity != nil
  }
  ```

  The input is not converted yet when `authorize:` runs; read the raw value
  from `context.form["value"]`, or check ownership in the action itself.
- **Let only signed-in users in** by serving the actions in a group with your
  authentication middleware:
  `app.grouped(UserSessionAuthenticator(), User.guardMiddleware()).serveActions(actions)`.
- **Requests from other sites are refused.** `serveActions` answers 403 to a
  request without the `HX-Request` header, which htmx always sends. A form or a
  script on another site cannot add that header without your server's CORS
  consent, so it cannot make a signed-in user's browser run an action. Keep
  session cookies `SameSite=Lax` or stricter too, and do not allow other origins
  in CORS with credentials. Pass `requiresHTMXHeader: false` only to serve
  clients that are not htmx.

## Topics

- ``Action``
- ``ActionInput``
- ``NoInput``
- ``ActionContext``
- ``ActionResult``
- ``ActionError``
- ``ServerAction``
- ``ActionRegistry``
