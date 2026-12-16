# Client state and animation

Keep small bits of state in the browser, switch tabs, and animate views in and out.

## Overview

Some interactions need no server: a menu that opens, a detail that shows, a tab
that is chosen. NebulaUI keeps their state in the browser with Alpine.js, which
`NebulaScripts` loads, but you write it in Swift: names are checked, and values are
quoted for you.

```swift
VStack(alignment: .leading) {
    Button("Details").toggles("open")
        .style(when: .state("open")) { $0.background(.secondaryBackground) }
    P("More about it.")
        .visible(when: "open")
        .transition(.opacity)
}
.clientState("open", false)
```

- `clientState(_:_:)` declares a state and its first value, a `Bool`, `Int`,
  `Double` or `String`, for the view and what it holds.
- `toggles(_:on:)` flips a state, and `sets(_:to:on:)` sets one, on a click or
  another event.
- `visible(when:)` shows the view only while a ``ClientCondition`` holds:
  a state's name, `.not(_:)`, `.equals(_:_:)`, or conditions joined with `and` and `or`.
- `style(when: .state(_:))` gives the view a style while a condition holds.

Use client state for what the server need not know. When the server should keep
the state, use a server action instead; see <doc:Interactions>.

## Tabs

``TabView`` shows one tab's content at a time, switching in the browser:

```swift
TabView(selection: "profile") {
    Tab("Profile", value: "profile") { ProfileForm() }
    Tab("Billing", value: "billing") { BillingForm() }
}
```

It follows the ARIA tabs pattern, so screen readers announce it as tabs and the
arrow keys move between them. Give each tab view on a page its own `id`.

## Transitions

`transition(_:animation:)` animates a view as `visible(when:)` shows and hides it,
and as htmx swaps it into the page, such as the content of a live region:

```swift
Div { menuItems }
    .visible(when: "open")
    .transition(.scale(0.95).combined(with: .opacity))
```

A ``Transition`` is the style the view enters from and leaves to: `.opacity`,
`.scale`, `.slide`, `.move(edge:)`, `.offset(y:)`, or your own with
`Transition(hidden:)`.

## Animation

`animation(_:)` eases every change of the view's style, such as a color that a
live update changes:

```swift
Span(status.title)
    .background(status.color)
    .animation(.spring(bounce: 0.2))
```

The animations are `.easeInOut`, `.easeIn`, `.easeOut`, `.linear` and `.spring`,
with `delay(_:)`. Transitions and animations stand still for people who ask their
system for less motion.

## Topics

- ``ClientValue``
- ``ClientCondition``
- ``TabView``
- ``Tab``
- ``TabBuilder``
- ``Transition``
- ``Animation``
