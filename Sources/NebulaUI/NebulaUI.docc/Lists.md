# Lists

Show rows in sections, with separators, labels and values, badges and an empty state.

## Rows and sections

A ``List`` is a column of rows. Each view the builder gives is a row; a `ForEach`
or a `for` loop gives a row for each element. With data, pass it to the list:

```swift
List(todos) { todo in
    TodoRow(todo: todo)
}
```

Group rows in a `Section`, with a header above them and a footer below:

```swift
List {
    Section("Account") {
        LabeledContent("Name", value: user.name)
        LabeledContent("Plan", value: "Pro")
    }
    Section("Inbox", footer: "Messages older than a year are archived.") {
        ForEach(folders) { folder in
            Text(folder.name).badge(folder.unread)
        }
    }
}
```

`Section` is Nebula's `<section>` element, with initializers that take a header
and a footer as text, or as HTML of your own: `Section { rows } header: { … } footer: { … }`.
A text header is an `<h3>`. A list is a `<ul>` with a `<li>` for each row or
section, and a section's rows are in a `<ul>` of their own, so screen readers
announce how many rows there are.

## Styles

``List/listStyle(_:)`` sets how the list and its sections look:

- ``ListStyle/insetGrouped``, the default: each section in a rounded card, and the
  rows outside a section in a card of their own.
- ``ListStyle/plain``: rows edge to edge, with separators.
- ``ListStyle/inset``: like plain, in one rounded card.
- ``ListStyle/sidebar``: compact rows without separators, for navigation. The row
  with the link to the page on screen, marked with `NavigationLink`'s
  `current(_:)`, is highlighted in the tint.

The styles use the semantic colors, so they follow dark mode. A style is a set of
CSS rules for the list's generated class, which select the rows, sections,
headers and footers in it: like `style(when:)`, it needs no style sheet, and lists
of the same style share one rule.

## Rows

These modifiers set the `<li>` of the row the view is in:

- `listRowSeparator(.hidden)` hides the separators above and below the row.
- `listRowBackground(_:)` fills the row.
- `listRowInsets(_:)` sets the space around the row's content.

Put them last on the row's view: another modifier after them wraps the view, and
the list no longer sees them. Outside a list they do nothing.

## Deleting, swiping and choosing rows

`onDelete(_:label:confirm:)` gives each row a delete button that runs an action with
the row's `id`. Pass `confirm` to ask first:

```swift
List(todos) { TodoRow(todo: $0) }
    .onDelete(deleteTodo, confirm: "Delete this to-do?")
```

`swipeActions(_:)` puts buttons of your own at a row's trailing edge, filled with
their tint:

```swift
MessageRow(message: message)
    .swipeActions {
        Button("Archive").onClick(archive, message.id)
        Button("Delete").onClick(delete, message.id).tint(.red)
    }
```

On touch screens a swipe to the left shows them, with no JavaScript: the row
scrolls sideways and snaps. With a mouse they show while the pointer is over the
row, and with the keyboard while something in the row has focus.

`List(_:selection:action:row:)` makes each row a button that runs an action with its
`id`; the row whose `id` is `selection` is highlighted. As with the controls, the
action stores the choice and sends the list back.

The delete button, and the ids rows are known by, need `Identifiable` elements or
`List(_:id:row:)`.

## Searching

``SearchField`` runs an action with what the user typed, once they pause, and puts
its answer in a target. `searchable(text:prompt:action:target:swap:)` puts one
above a view:

```swift
let search = Action(responding: "todos.search", input: String.self) { query, _ in
    .html { TodoList(todos: await store.matching(query)) }
}

Live(.todos) { TodoList(todos: todos) }
    .searchable(prompt: "Search to-dos", action: search, target: "#todos")
```

Put the field outside the part the answer replaces, so it keeps its text and
focus. The answer goes to the page that searched; a live update afterwards shows
every page the whole list again.

## Labels, badges and empty lists

``LabeledContent`` shows a label at the leading edge and a value, in the secondary
color, at the trailing one: `LabeledContent("Version", value: "1.2")`, or any view
as the value.

`badge(_:)` shows a count or a short label at the end of a row. A count of zero, or
a `nil` label, shows nothing.

``ContentUnavailableView`` says there is nothing to show, with an optional icon and
buttons:

```swift
if todos.isEmpty {
    ContentUnavailableView("No to-dos", description: "Add one above.") {
        Icon(.listTodo)
    }
} else {
    List(todos) { TodoRow(todo: $0) }
}
```

## Topics

- ``List``
- ``ListStyle``
- ``ListBuilder``
- ``ListItem``
- ``SectionContent``
- ``ListRow``
- ``Visibility``
- ``LabeledContent``
- ``Badged``
- ``ContentUnavailableView``
- ``SearchField``
