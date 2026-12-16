# Getting started

Add Nebula to a package and render your first page.

## Add the package

Add Nebula to the dependencies in your `Package.swift`, then add the product
that matches your server to your target:

```swift
dependencies: [
    .package(url: "https://github.com/devswiftzone/nebula.git", from: "0.4.3"),
],
targets: [
    .executableTarget(
        name: "App",
        dependencies: [
            // Pick one:
            .product(name: "NebulaVapor", package: "nebula"),
            // .product(name: "NebulaHummingbird", package: "nebula"),
            // .product(name: "Nebula", package: "nebula"),  // only the DSL
        ]
    ),
]
```

| Product | Use it for |
| --- | --- |
| `Nebula` | The HTML DSL, htmx and Alpine.js modifiers, htmx header types. No dependencies. |
| `NebulaAssets` | The embedded htmx and Alpine.js scripts, to serve them from another framework. |
| `NebulaVapor` | Nebula, plus responses, `request.htmx` and script serving for Vapor. |
| `NebulaHummingbird` | The same for Hummingbird 2. |

`NebulaVapor` and `NebulaHummingbird` re-export `Nebula`, so one import is enough.

## Write a page

A page is a ``Document``: a title, extra `<head>` content and a body.

```swift
import Nebula

struct HomePage: HTML {
    var name: String

    var body: some HTML {
        Document(title: "Hello") {
            NebulaScripts()
        } body: {
            Main {
                H1("Hello, \(name)!")
                P {
                    "Built with "
                    A("Nebula").href("https://github.com/devswiftzone/nebula")
                }
            }
            .class("container")
        }
    }
}
```

## Render it

``HTML/render()`` returns a `String`. Servers use ``HTML/render(into:)``, which
writes UTF-8 bytes without going through a `String`:

```swift
let html = HomePage(name: "Ada").render()
```

With NebulaVapor or NebulaHummingbird you return an `HTMLResponse` instead,
which renders the page and sets the content type. See <doc:Vapor> and
<doc:Hummingbird>.

## Escaping

Strings in a builder become ``Text``, and attribute values are escaped too, so
text from users cannot add markup. Use ``RawHTML`` only for markup you trust,
such as an inline script you wrote.
