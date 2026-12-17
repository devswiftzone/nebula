# Live updates

Update part of a page on every connected client when something changes on the server.

## Overview

A ``Live`` region is part of a page that the server can replace on every open
copy of the page at once: a counter, a list of messages, a status badge. It uses
server-sent events and htmx's SSE extension, so you write no JavaScript.

There are three pieces: a channel, a region in the page, and a send on the server.

## Name a channel

A ``LiveChannel`` names a stream of updates. Declare your channels once, so the
page and the server cannot disagree on a name:

```swift
extension LiveChannel {
    static let counter: LiveChannel = "counter"
}
```

## Mark the live region

Wrap the part of the page that changes in ``Live``, and put
``AttributedHTML/live(at:)`` on an element that holds all the live regions. That
element opens the page's single connection:

```swift
struct HomePage: HTMLPage {
    var count: Int

    var body: some HTML {
        Document(title: "Home") {
            NebulaScripts()  // htmx, its SSE extension and Alpine.js
        } body: {
            Main {
                H1("Hello")
                Live(.counter) {
                    Counter(count: count)
                }
            }
            .live()
        }
    }
}
```

When an update arrives on `.counter`, the region's content is replaced by the
HTML that was sent.

## Send updates

Serve the connections once, then send HTML from any route. Every connected
client receives it:

```swift
app.serveLive()  // or router.serveLive() with Hummingbird

app.post("counter", "increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }
    return HTMLResponse { Counter(count: count) }
}
```

The client that sent the request gets the update twice, from its response and
from the live connection. Both hold the same HTML, so nothing flickers. To rely on
the live connection alone, return an empty response instead.

## Hubs

A ``LiveHub`` holds the connected clients. ``LiveHub/shared`` is used when you
pass none. Create your own hub to keep separate groups of clients apart, or to
give each test a fresh one:

```swift
let lobby = LiveHub()
app.serveLive(lobby, at: "/lobby/live")
// in the page: .live(at: "/lobby/live")
```

Idle connections get a heartbeat every 25 seconds, so proxies do not close them.
NebulaVapor and NebulaHummingbird close the connections when the app shuts down,
so shutdown does not wait for them.

## Security

By default every connection is public, and a send reaches every public client:
anyone who can reach the live path receives the HTML you send. That is right for
a shared counter, wrong for one user's data.

Give each connection a scope, derived from the host framework's session, and
send to that scope. A scoped send reaches only connections of that scope; an
unscoped send reaches only public connections, never scoped ones.

With Vapor, derive the scope from the session or the signed-in user:

```swift
app.serveLive(scope: { req in
    req.session.data["userID"]  // nil for a signed-out visitor: a public connection
})

app.post("inbox", "refresh") { req in
    // `to: nil` means a PUBLIC broadcast to every public connection. Guard the
    // optional user ID BEFORE sending: passing a signed-out visitor's nil would
    // silently widen one user's update to everyone.
    guard let userID = req.session.data["userID"] else {
        throw Abort(.unauthorized)
    }
    // Only that user's connections receive the update:
    await LiveHub.shared.send(.inbox, to: userID) { Inbox(messages) }
    return HTMLResponse { Inbox(messages) }
}
```

With Hummingbird, derive it from the context's identity:

```swift
router.serveLive(scope: { _, context in
    context.identity?.userID  // your RequestContext's signed-in user
})
```

If the closure throws, the connection is refused: an `Abort` (Vapor) or
`HTTPError` (Hummingbird) keeps its status, any other error answers 500.

Scope names stay on the server. They are never sent to the client or rendered
into the page, so pick names an outsider cannot guess, such as a user ID from
the session, not a name the client chooses.

A scoped send that matches no connection is a silent no-op by design: `send`
returns `Void` and reports no delivery result, so an update for a scope with no
live connections — a user who closed their last tab, or a scope string that no
longer matches after re-login — is discarded. Derive the scopes you send to from
the same source as the `serveLive` closure, so the two cannot drift apart.

## Topics

- ``Live``
- ``LiveChannel``
- ``LiveHub``
- ``LiveEvent``
- ``HTMXSSEScript``
