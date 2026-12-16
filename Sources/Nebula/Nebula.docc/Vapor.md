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

## Return pages directly

Make a page conform to `HTMLPage` and a route can return it without wrapping
it in `HTMLResponse`. It is sent with status 200 and no htmx headers:

```swift
struct HomePage: HTMLPage {
    var body: some HTML {
        Document(title: "Home") { NebulaScripts() } body: { H1("Hello") }
    }
}

app.get { _ in HomePage() }
```

A route that returns different pages, such as a fragment for htmx and the whole
page otherwise, still returns `HTMLResponse`, so both branches have one type.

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

## Live updates

Serve live connections once, then send HTML to every open page from any route.
See <doc:LiveUpdates> for the page side:

```swift
app.serveLive()

app.post("counter", "increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }
    return HTMLResponse { Counter(count: count) }
}
```

The connections are closed when the app shuts down.

## Vapor 5

`NebulaVapor` builds against Vapor 4 by default. To build it against Vapor 5,
turn on the package's `Vapor5` trait; the API stays the same:

```swift
.package(url: "https://github.com/devswiftzone/nebula.git", from: "0.4.1", traits: ["Vapor5"]),
```

If Vapor 5 is resolved but the trait is off, NebulaVapor stops the build with
an error that says to add the trait.
