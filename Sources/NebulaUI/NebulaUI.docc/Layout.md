# Layout

Place views in rows, columns and layers.

## Overview

``VStack`` lays out its children in a column, ``HStack`` in a row, and
``ZStack`` on top of each other. Each takes an alignment and, for the first two,
the spacing between children, 8 pixels unless you give another:

```swift
VStack(alignment: .leading, spacing: 4) {
    H2("Ada Lovelace")
    P("Mathematician")
}

HStack {
    Span("Total")
    Spacer()              // pushes the price to the trailing edge
    Span("$12")
}

ZStack(alignment: .bottomLeading) {
    Image("/beach.jpg", alt: "A beach").resizable().aspectRatio(contentMode: .fill)
    Span("Summer").foregroundStyle(.white).padding(8)
}
.frame(height: 200)
```

Stacks are flexbox and grid containers, written as inline styles. A ``ZStack``
also needs one CSS rule, which ``UIStyles`` adds; put it once in the page's
`<head>`.

``Color`` is a view too: in a ``ZStack`` it fills the stack, behind what follows.
``Divider`` draws a line across the stack it is in.

## Sizes

``Length`` is pixels for number literals, and has ``Length/rem(_:)``,
``Length/percent(_:)`` and ``Length/infinity`` for the rest.
`.frame(maxWidth: .infinity)` takes all the width the container offers, and
`.frame(alignment:)` places the content inside the frame.

Leading and trailing follow the writing direction, so a page in Arabic or
Hebrew lays out the right way.
