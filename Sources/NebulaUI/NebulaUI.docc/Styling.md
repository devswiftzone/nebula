# Styling

Style any element with modifiers, the way you style SwiftUI views.

## Overview

The modifiers add to the element's `style` attribute and return the same
element, so they chain, and they work on every Nebula element:

```swift
P("Saved")
    .padding(.horizontal, 12)
    .padding(.vertical, 4)
    .background(.green.opacity(0.15))
    .foregroundStyle(.green)
    .font(.caption.bold())
    .cornerRadius(999)
```

Setting the same property twice keeps the last value. The modifiers are
`padding`, `background`, `foregroundStyle`, `frame`, `cornerRadius`, `border`,
`opacity`, `shadow`, `font`, `fontWeight`, `bold`, `italic`,
`multilineTextAlignment`, `offset`, `scaleEffect` and `cursor`.

On a component, which is not an element, a modifier wraps the component in a
`<div>`, and the modifiers after it style that same `<div>`.

### One element, one style

In SwiftUI each modifier wraps the view, so their order matters: `.padding()`
after `.background(.blue)` adds space outside the blue. Here the modifiers on an
element all go into its one `style`, and a property set twice keeps the last
value. To add space around a background, put the outer padding on a wrapper:

```swift
Div {
    Span("New").padding(.horizontal, 8).background(.blue).clipShape(Capsule())
}
.padding(10)
```

## Colors and fonts

``Color`` has the named colors of SwiftUI, and takes any CSS color:
`Color("#1e293b")`, `Color(red: 0.2, green: 0.4, blue: 1)`. Use
``Color/opacity(_:)`` for a lighter shade.

``Font`` has the text styles of SwiftUI, from ``Font/largeTitle`` to
``Font/caption2``, and ``Font/system(size:weight:design:)`` for the rest.

## A style of your own

``UIStyle`` has the same modifiers, and ``UIStyle/setting(_:_:)`` for any other
CSS property. Apply one with `uiStyle(_:)`:

```swift
let pill = UIStyle().padding(.horizontal, 12).cornerRadius(999).setting("white-space", "nowrap")
Span("New").uiStyle(pill)
```
