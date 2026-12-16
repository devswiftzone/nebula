# Components

Split pages into reusable pieces, and set attributes with modifiers.

## Write a component

A component is a type that conforms to ``HTML`` and describes its ``HTML/body``.
It takes its data as properties, like a SwiftUI view:

```swift
struct Card<Content: HTML>: HTML {
    var title: String
    @HTMLBuilder var content: Content

    var body: some HTML {
        Article {
            H2(title).class("card-title")
            content
        }
        .class("card")
    }
}

Card(title: "Welcome") {
    P("Components nest like any other element.")
}
```

## Control flow

``HTMLBuilder`` accepts `if`, `if let`, `switch` and `for`, and turns plain
strings into escaped ``Text``:

```swift
Ul {
    if todos.isEmpty {
        Li("Nothing to do")
    }
    for todo in todos {
        TodoItem(todo: todo)
    }
}
```

``ForEach`` does the same as `for`, for code that prefers a value. ``Group``
gathers several pieces without adding an element around them.

## Modifiers

Every modifier returns a copy of the element with an attribute set, so they
chain in any order:

```swift
Input()
    .type("email")
    .name("email")
    .placeholder("you@example.com")
    .required()
    .class("input")
    .class("input-error", when: hasError)
```

- `class` adds to the classes already set instead of replacing them, and
  `class(_:when:)` adds them only when a condition holds.
- Boolean attributes, such as `disabled` or `checked`, take a `Bool`, and
  `false` leaves them out.
- ``AttributedHTML/attribute(_:_:)`` sets any attribute the DSL has no
  modifier for, and ``AttributedHTML/data(_:_:)`` and
  ``AttributedHTML/aria(_:_:)`` set `data-*` and `aria-*` attributes.

Modifiers that only make sense on some elements, such as `href` or `src`,
are only offered there.

## Elements

The type aliases in ``Tags`` cover the HTML elements: `Div`, `P`, `A`,
`Button`, `Form`, `Input`, `Img` and the rest. Elements whose content is text
can be made from a string: `P("Hello")`, `Button("Save")`. `Script` and `Style`
take ``RawHTML``, because their content must not be escaped.
