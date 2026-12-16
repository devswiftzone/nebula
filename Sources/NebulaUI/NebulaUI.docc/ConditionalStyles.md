# Conditional styles

Change a view's style on hover, focus or press, on small screens, and in dark mode.

## Overview

Inline styles apply all the time. `style(when:_:)` adds a style that applies only
when a ``StyleCondition`` holds:

```swift
Button("Save")
    .buttonStyle(.borderedProminent)
    .style(when: .compact) { $0.frame(maxWidth: .infinity) }

Div { card }
    .padding(24)
    .style(when: .compact) { $0.padding(12) }
    .style(when: .dark) { $0.shadow(radius: 0) }
```

The conditions are:

- **States:** `.hover`, `.focus`, `.focusVisible`, `.focusWithin`, `.pressed`,
  `.disabled` and `.enabled`, with the shortcuts `hoverStyle`, `focusStyle`,
  `pressedStyle` and `disabledStyle`.
- **Sizes:** `.compact` (narrower than 640 points), `.regular`, and
  `.minWidth(_:)` and `.maxWidth(_:)`.
- **Preferences:** `.dark`, `.light` and `.reducedMotion`.
- Your own, with `.custom(selector:media:)`.

Combine them with `and`: `.hover.and(.enabled)` or `.dark.and(.compact)`.

## How it works

Each conditional style becomes a CSS rule for a class named after the rule, such
as `n-3f9a2c1b`, and the view gets the class. Its declarations are `!important`,
so they win over the view's inline style.

Nebula collects the rules while it renders. In a ``Document`` they go into a
`<style>` at the end of `<head>`. In a fragment, such as an htmx response or a
live update, they go into a `<style>` before the fragment, which Nebula's runtime
script, loaded by `NebulaScripts`, moves into `<head>` once. The same rule always
gets the same class, so a rule that arrives twice is harmless.

## Responsive layout

`stacksVertically(when:)` turns an ``HStack`` into a column on narrow screens,
and `hidden(when:)` removes a view under a condition:

```swift
HStack(spacing: 24) {
    Sidebar().hidden(when: .compact)
    Content()
}
.stacksVertically(when: .compact)
```

## Dark mode

`Color(light:dark:)` makes a color with a value for each appearance, and the
semantic colors, ``Color/background``, ``Color/secondaryBackground``,
``Color/tertiaryBackground``, ``Color/label``, ``Color/secondaryLabel`` and
``Color/separator``, use it.

These colors follow the `color-scheme` of the page, which is light unless you set
it. Put `.preferredColorScheme(nil)` on the ``Document`` to follow the system, or
`.preferredColorScheme(.dark)` to force one:

```swift
Document(title: "Notes") { NebulaScripts(); UIStyles() } body: { app }
    .background(.background)
    .foregroundStyle(.label)
    .preferredColorScheme(nil)
```

Form controls and scroll bars follow the color scheme too. `.style(when: .dark)`
follows the system's setting, whatever the page's color scheme is.

## Topics

- ``StyleCondition``
- ``ColorScheme``
