# ``Nebula``

Build web pages in Swift, with htmx and Alpine.js built in.

## Overview

Nebula is a result-builder DSL for HTML. You describe pages with Swift
structs, the way you describe views in SwiftUI, and chain modifiers to set
attributes. The compiler checks the structure, and text is escaped by default.

```swift
import Nebula

struct TodoItem: HTML {
    var title: String
    var isDone: Bool

    var body: some HTML {
        Li {
            Input().type("checkbox").checked(isDone)
            Span(title)
        }
        .class("todo")
        .class("done", when: isDone)
    }
}
```

htmx and Alpine.js attributes are typed modifiers, such as ``AttributedHTML/hxPost(_:)``
and ``AttributedHTML/xData(_:)``, and both scripts ship inside the package, so a page
needs no CDN. The `NebulaVapor` and `NebulaHummingbird` modules send pages
from those frameworks and serve the scripts. The `NebulaUI` module adds
SwiftUI-like stacks and modifiers, and events that run server actions.

The `Nebula` module has no dependencies and does not use Foundation.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:Components>
- ``HTML``
- ``HTMLBuilder``
- ``Document``

### Forms

- <doc:Forms>
- ``FormField``
- ``FormValidation``
- ``TextField``

### htmx and Alpine.js

- <doc:HTMX>
- <doc:Alpine>
- <doc:LiveUpdates>
- <doc:ServerActions>
- ``HTMXScript``
- ``HTMXSSEScript``
- ``AlpineScript``
- ``NebulaRuntimeScript``
- ``NebulaScripts``

### Servers

- <doc:Vapor>
- <doc:Hummingbird>
- ``HXRequest``
- ``HXResponse``

### Building blocks

- ``Text``
- ``RawHTML``
- ``Group``
- ``ForEach``
- ``EmptyHTML``
- ``AnyHTML``
- ``TupleHTML``
- ``ConditionalHTML``
- ``HTMLElement``
- ``HTMLVoidElement``
- ``Tags``
- ``AttributedHTML``
- ``HTMLAttribute``
- ``HTMLAttributes``
- ``PrimitiveHTML``
- ``HTMLRenderer``
