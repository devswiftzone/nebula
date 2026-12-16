# htmx

Make requests from HTML and swap in what the server sends back.

## Load htmx

Nebula embeds htmx, so no CDN is needed. Put ``HTMXScript`` (or
``NebulaScripts``, for htmx and Alpine.js) in the page's `<head>`, and have your
server serve the scripts with `serveNebulaScripts()`:

```swift
Document(title: "Todos") {
    HTMXScript()
} body: {
    TodoList(todos: todos)
}
```

The script's file name holds its version, so the integrations send it with
`Cache-Control: immutable` and browsers download it once.

## Attributes

Each `hx-*` attribute is a modifier. Swaps, targets and triggers are typed
values, so typos are compile errors:

```swift
Button("Delete")
    .hxDelete("/todos/\(todo.id)")
    .hxTarget(.closest("li"))
    .hxSwap(.outerHTML.swap(.milliseconds(200)))
    .hxConfirm("Delete this todo?")

Input()
    .type("search")
    .name("q")
    .hxGet("/search")
    .hxTrigger(.event("input").changed().delay(.milliseconds(300)), .event("search"))
    .hxTarget("#results")
```

- Requests: ``AttributedHTML/hxGet(_:)``, ``AttributedHTML/hxPost(_:)``,
  ``AttributedHTML/hxPut(_:)``, ``AttributedHTML/hxPatch(_:)``,
  ``AttributedHTML/hxDelete(_:)``.
- Where the response goes: ``AttributedHTML/hxTarget(_:)`` with ``HXTarget``,
  ``AttributedHTML/hxSwap(_:)`` with ``HXSwap``, ``AttributedHTML/hxSelect(_:)``.
- When the request happens: ``AttributedHTML/hxTrigger(_:)`` with ``HXTrigger``.
- What it sends: ``AttributedHTML/hxVals(_:)-(String)``,
  ``AttributedHTML/hxInclude(_:)``, ``AttributedHTML/hxHeaders(_:)``.
- History: ``AttributedHTML/hxPushURL(_:)-(Bool)``, ``AttributedHTML/hxReplaceURL(_:)-(Bool)``,
  and ``AttributedHTML/hxBoost(_:)`` for links and forms.
- Events: ``AttributedHTML/hxOn(_:_:)``.
- Anything else: ``AttributedHTML/hx(_:_:)`` sets `hx-<name>`.

Values given as a dictionary, as in `hxVals(["id": "42"])`, are encoded as JSON.

## Request headers

``HXRequest`` reads the headers htmx sends. The Vapor and Hummingbird
integrations expose it as `request.htmx`, which lets one route send a whole
page to the browser and just a fragment to htmx:

```swift
if request.htmx.isRequest {
    return HTMLResponse { TodoList(todos: todos) }
}
return HTMLResponse { TodoPage(todos: todos) }
```

## Response headers

``HXResponse`` builds the headers that tell htmx what to do next, such as
redirecting, triggering events or swapping somewhere else:

```swift
HTMLResponse(htmx: HXResponse().trigger("todo-added").retarget("#todos")) {
    TodoItem(todo: todo)
}
```

## Topics

- ``HXSwap``
- ``HXTarget``
- ``HXTrigger``
- ``HXRequest``
- ``HXResponse``
- ``HTMXScript``
