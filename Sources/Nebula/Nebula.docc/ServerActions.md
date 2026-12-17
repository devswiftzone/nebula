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

An action made with ``Action/init(responding:_:authorize:)`` returns an ``ActionResult``,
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
  refuse: the request answers 403 and nothing changes. The refusal is an
  ``ActionError/forbidden(action:cause:)``: `cause` is `nil` for a deliberate
  denial (`false`), or the thrown error's description, preserved for
  diagnostics. The response is 403 either way. By default every request is
  allowed.

  Keep `authorize:` as the authentication or coarse gate, and check ownership
  in the action, on the input the framework converted. The ownership lookup and
  the mutation must read the same records: one `store` here provides both
  `owner(of:)` and `delete(id:)`.

  ```swift
  // NebulaVapor
  app.serveLive(scope: { req in try req.auth.get(User.self)?.id.description })

  let deleteTodo = Action("todo.delete", input: Int.self) { id, context in
      let user = try context.request.auth.require(User.self)
      guard try await store.owner(of: id) == user.id else {
          throw Abort(.forbidden)
      }
      let remaining = await store.delete(id: id)
      // One user's data goes only to that user's scope, derived from the same
      // source as serveLive's closure above — never broadcast it unscoped.
      await LiveHub.shared.send(.todos, to: user.id.description) { TodoList(todos: remaining) }
  } authorize: { context in
      context.request.auth.has(User.self)
  }
  ```

  In NebulaHummingbird, read the signed-in user from the router's request
  context, and make the same ownership check in the action:

  ```swift
  // NebulaHummingbird
  router.serveLive(scope: { _, context in context.identity?.id.description })

  let deleteTodo = Action("todo.delete", input: Int.self) { id, context in
      guard let user = context.requestContext(as: AppRequestContext.self)?.identity else {
          throw HTTPError(.unauthorized)
      }
      guard try await store.owner(of: id) == user.id else { throw HTTPError(.forbidden) }
      let remaining = await store.delete(id: id)
      // The owner's scope, from the same identity serveLive's closure reads.
      await LiveHub.shared.send(.todos, to: user.id.description) { TodoList(todos: remaining) }
  } authorize: { context in
      context.requestContext(as: AppRequestContext.self)?.identity != nil
  }
  ```

  The input is not converted yet when `authorize:` runs, so do not compute an
  authorization decision from a second, independent parse of
  `context.form["value"]`: it can disagree with the framework's conversion, and
  a malformed value would answer 403 where it should answer 400. Check
  ownership in the action, as above, where a malformed value still answers
  400. If a check must read the raw value in `authorize:`, parse it with one
  shared helper whose accept/reject decisions match the input's conversion, so
  the two cannot drift.

  A scoped send reaches only that user's connections; an unscoped send is a
  public broadcast. Derive the scope you send to from the same source as the
  `serveLive` closure, as in <doc:LiveUpdates>.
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
