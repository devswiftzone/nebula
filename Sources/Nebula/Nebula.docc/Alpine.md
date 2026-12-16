# Alpine.js

Add client-side state for interactions that need no request.

## Load Alpine.js

Nebula embeds Alpine.js. Put ``AlpineScript`` (or ``NebulaScripts``) in the
page's `<head>` and serve the scripts with `serveNebulaScripts()`.
``AlpineScript`` loads Alpine with `defer`, as Alpine requires, and adds the CSS
that makes `x-cloak` hide elements until Alpine starts.

## Directives

Each directive is a modifier. The JavaScript you pass is written into the
attribute as it is, escaped as an attribute value, so write it as you would in
a template:

```swift
Div {
    Button("Options")
        .xOn("click", "open = !open")
    Ul {
        Li("Profile")
        Li("Sign out")
    }
    .xShow("open")
    .xTransition()
    .xOn("click", "open = false", modifiers: .outside)
    .xCloak()
}
.xData("{ open: false }")
```

- State: ``AttributedHTML/xData(_:)``, ``AttributedHTML/xInit(_:)``,
  ``AttributedHTML/xEffect(_:)``, ``AttributedHTML/xRef(_:)``.
- Events: ``AttributedHTML/xOn(_:_:modifiers:)``.
- Bindings: ``AttributedHTML/xBind(_:_:)``, ``AttributedHTML/xModel(_:modifiers:)``,
  ``AttributedHTML/xText(_:)``, ``AttributedHTML/xHTML(_:)``.
- Showing and hiding: ``AttributedHTML/xShow(_:modifiers:)``,
  ``AttributedHTML/xTransition(modifiers:)``, ``AttributedHTML/xCloak()``.
- Templates: ``AttributedHTML/xIf(_:)``, ``AttributedHTML/xFor(_:)``,
  ``AttributedHTML/xKey(_:)`` and ``AttributedHTML/xTeleport(_:)``, on a `Template`.
- Anything else: ``AttributedHTML/alpine(_:_:modifiers:)`` sets `x-<directive>`.

## Modifiers

``AlpineModifier`` holds the directive modifiers, such as `.prevent`,
`.outside`, `.debounce(.milliseconds(300))` or the key names for keyboard
events. Pass any number of them:

```swift
Form { … }
    .xOn("submit", "save()", modifiers: .prevent)

Input()
    .xOn("keydown", "search()", modifiers: .enter)
    .xModel("query", modifiers: .debounce(.milliseconds(300)))
```

## Transitions with CSS classes

To animate with your own classes, such as Tailwind's, set each phase with
``AlpineTransitionPhase``:

```swift
Div { … }
    .xShow("open")
    .xTransition(.enter, "transition ease-out duration-200")
    .xTransition(.enterStart, "opacity-0 scale-95")
    .xTransition(.enterEnd, "opacity-100 scale-100")
```

## htmx and Alpine together

Use htmx for anything the server decides and Alpine for state that lives only
in the browser, such as menus, tabs and modals. Both read attributes, so the
same element can carry `hx-*` and `x-*` modifiers.

## Topics

- ``AlpineModifier``
- ``AlpineTransitionPhase``
- ``AlpineScript``
