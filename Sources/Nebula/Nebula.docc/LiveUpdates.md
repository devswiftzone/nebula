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
NebulaVapor closes the connections when the app shuts down. With Hummingbird, call
``LiveHub/finishAll()`` when your app shuts down.

## Topics

- ``Live``
- ``LiveChannel``
- ``LiveHub``
- ``LiveEvent``
- ``HTMXSSEScript``
