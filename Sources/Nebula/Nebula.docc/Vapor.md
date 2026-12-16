# Vapor

Send Nebula pages from a Vapor app.

## Set up

Add the `NebulaVapor` product to your target. It re-exports `Nebula`, so you
need only one import:

```swift
import NebulaVapor
import Vapor
```

Serve the embedded scripts once, when you configure the app. They are served
under `/_nebula` by default, which is where ``HTMXScript``, ``AlpineScript``
and ``NebulaScripts`` link to:

```swift
app.serveNebulaScripts()
// or, with another path, which the script tags must match:
app.serveNebulaScripts(at: "/assets")  // NebulaScripts(basePath: "/assets")
```

## Respond with HTML

Return an `HTMLResponse` from a route. It renders the HTML straight to bytes
and sets `Content-Type: text/html; charset=utf-8`:

```swift
app.get { _ in
    HTMLResponse { HomePage() }
}

app.post("todos") { req in
    let todo = try await createTodo(req)
    return HTMLResponse(status: .created, htmx: HXResponse().trigger("todo-added")) {
        TodoItem(todo: todo)
    }
}
```

## Read htmx headers

`req.htmx` is an ``HXRequest``. Use it to send a fragment to htmx and the whole
page to everyone else:

```swift
app.get("todos") { req in
    let todos = try await loadTodos(req)
    if req.htmx.isRequest {
        return HTMLResponse { TodoList(todos: todos) }
    }
    return HTMLResponse { TodoPage(todos: todos) }
}
```

## Vapor 5

`NebulaVapor` builds against Vapor 4 by default. To build it against Vapor 5,
turn on the package's `Vapor5` trait; the API stays the same:

```swift
.package(url: "https://github.com/devswiftzone/nebula.git", from: "0.1.0", traits: ["Vapor5"]),
```
