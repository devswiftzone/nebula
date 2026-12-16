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

## Grids

``LazyVGrid`` lays its children out in columns described by ``GridItem``s. An
adaptive column fits as many columns as the width allows, so a gallery needs no
breakpoints:

```swift
LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 16)], spacing: 16) {
    ForEach(photos) { photo in
        Image(photo.url, alt: photo.caption).resizable().aspectRatio(1, contentMode: .fill)
    }
}
```

``LazyHGrid`` does the same with rows, and grows sideways. Every cell is rendered:
the browser lays out the page, so nothing is lazy.

``Grid`` and ``GridRow`` make a table-like grid, whose columns are as wide as
their widest cell, for forms and key–value lists. Each child of a row is a cell.

## Scrolling

``ScrollView`` scrolls its content along the axes you give it. A vertical scroll
view needs a height, from `.frame(height:)`, `.frame(maxHeight:)` or its
container. `showsIndicators: false` hides the scroll bars.

## Text and accessibility

Text modifiers include `.lineLimit(_:)`, `.underline()`, `.strikethrough()`,
`.tracking(_:)`, `.lineSpacing(_:)`, `.textCase(_:)`, `.monospacedDigit()` and
`.textSelection(_:)`. Layout ones include `.padding(EdgeInsets(...))`,
`.fixedSize()`, `.layoutPriority(_:)` and `.hidden()`, which keeps the view's space.

Accessibility modifiers write ARIA attributes: `.accessibilityLabel(_:)`,
`.accessibilityHint(_:)`, `.accessibilityValue(_:)`, `.accessibilityHidden()`,
`.accessibilityAddTraits(_:)` and `.accessibilityHeading(_:)`.

``IconLabel`` shows a title after an icon, which screen readers skip. Use
`IconLabel("Settings", image: "/gear.svg")` with an image of your own, or the
NebulaIcons module for Lucide's icons.
