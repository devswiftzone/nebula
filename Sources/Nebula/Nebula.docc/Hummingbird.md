# Hummingbird

Send Nebula pages from a Hummingbird 2 app.

## Set up

Add the `NebulaHummingbird` product to your target. It re-exports `Nebula`, so
you need only one import:

```swift
import Hummingbird
import NebulaHummingbird
```

Serve the embedded scripts once, when you build the router. They are served
under `/_nebula` by default, which is where ``HTMXScript``, ``AlpineScript``
and ``NebulaScripts`` link to:

```swift
let router = Router()
router.serveNebulaScripts()
// or, with another path, which the script tags must match:
router.serveNebulaScripts(at: "/assets")  // NebulaScripts(basePath: "/assets")
```

## Respond with HTML

Return an `HTMLResponse` from a route. It is a `ResponseGenerator` that
renders the HTML straight to bytes and sets `Content-Type: text/html; charset=utf-8`:

```swift
router.get("/") { _, _ in
    HTMLResponse { HomePage() }
}

router.post("/todos") { request, context in
    let todo = try await createTodo(request, context)
    return HTMLResponse(status: .created, htmx: HXResponse().trigger("todo-added")) {
        TodoItem(todo: todo)
    }
}
```

## Return pages directly

Make a page conform to `HTMLPage`, which is a `ResponseGenerator`, and a route
can return it without wrapping it in `HTMLResponse`. It is sent with status 200
and no htmx headers:

```swift
struct HomePage: HTMLPage {
    var body: some HTML {
        Document(title: "Home") { NebulaScripts() } body: { H1("Hello") }
    }
}

router.get("/") { _, _ in HomePage() }
```

## Read htmx headers

`request.htmx` is an ``HXRequest``. Use it to send a fragment to htmx and the
whole page to everyone else:

```swift
router.get("/todos") { request, _ in
    let todos = try await loadTodos()
    if request.htmx.isRequest {
        return HTMLResponse { TodoList(todos: todos) }
    }
    return HTMLResponse { TodoPage(todos: todos) }
}
```

## Live updates

Serve live connections once, then send HTML to every open page from any route.
See <doc:LiveUpdates> for the page side:

```swift
router.serveLive()

router.post("/counter/increment") { _, _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }
    return HTMLResponse(Counter(count: count))
}
```

Call `await LiveHub.shared.finishAll()` when your app shuts down, so graceful
shutdown does not wait for open connections.
