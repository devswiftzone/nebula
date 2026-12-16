import NebulaIcons
import NebulaUI

extension LiveChannel {
    /// The to-do list's updates, which every open copy of the home page shows.
    public static let todos: LiveChannel = "todos"
}

/// The fields of the form that adds a to-do. The rules are checked in the browser
/// and again on the server.
public enum TodoFields {
    public static let title = FormField(
        "title",
        label: "New to-do",
        placeholder: "What needs doing?",
        rules: [
            .required(message: "Write what needs doing."),
            .maxLength(TodoStore.maxTitleLength),
        ]
    )

    public static let all = [title]
}

/// One thing to do.
public struct Todo: Sendable, Identifiable, Equatable {
    public let id: Int
    public var title: String
    public var isDone: Bool
}

/// The to-do list, kept in memory and shared by every request.
public actor TodoStore {
    /// The longest title kept; longer ones are cut.
    public static let maxTitleLength = 200

    private var todos: [Todo] = []
    private var nextID = 1

    public init() {}

    /// The to-dos, oldest first.
    public var all: [Todo] { todos }

    /// Adds a to-do. Titles are trimmed, and a blank one adds nothing.
    @discardableResult
    public func add(title: String) -> [Todo] {
        let title = String(title.trimmingWhitespace.prefix(Self.maxTitleLength))
        if !title.isEmpty {
            todos.append(Todo(id: nextID, title: title, isDone: false))
            nextID += 1
        }
        return todos
    }

    /// Marks a to-do done, or not done.
    @discardableResult
    public func toggle(id: Int) -> [Todo] {
        if let index = todos.firstIndex(where: { $0.id == id }) {
            todos[index].isDone.toggle()
        }
        return todos
    }

    /// Removes a to-do.
    @discardableResult
    public func delete(id: Int) -> [Todo] {
        todos.removeAll { $0.id == id }
        return todos
    }

    /// Removes every to-do that is done.
    @discardableResult
    public func clearDone() -> [Todo] {
        todos.removeAll(where: \.isDone)
        return todos
    }
}

extension String {
    var trimmingWhitespace: Substring {
        let isSpace: (Character) -> Bool = { $0.isWhitespace }
        guard let start = firstIndex(where: { !isSpace($0) }),
            let end = lastIndex(where: { !isSpace($0) })
        else { return "" }
        return self[start...end]
    }
}

/// The to-do card: a form to add to-dos and the live list.
public struct TodoCard: HTML {
    public var todos: [Todo]

    public init(todos: [Todo]) {
        self.todos = todos
    }

    public var body: some HTML {
        Div {
            H3("Live to-do list").class("font-semibold")
            P("Add, tick and delete. Every open page sees the change at once.")
                .class("text-sm text-slate-600 dark:text-slate-400")

            TodoForm()

            // Replaced on every open page when the server sends a new list. The
            // search answers this page alone, with the matching to-dos.
            Live(.todos) {
                TodoList(todos: todos)
            }
            .searchable(prompt: "Search to-dos", action: DemoActions.searchTodos, target: "#todos")
            .padding(.top, 16)
        }
        .card()
        .class("md:col-span-2")
    }
}

/// The form that adds a to-do.
///
/// A valid to-do answers with the new list and, out of band, an empty form. An
/// invalid one answers with status 422 and this form with its errors.
public struct TodoForm: HTML {
    public var validation: FormValidation
    /// Whether the form replaces the one in the page out of band, beside another response.
    public var isOutOfBand: Bool

    public init(_ validation: FormValidation = .empty, outOfBand: Bool = false) {
        self.validation = validation
        self.isOutOfBand = outOfBand
    }

    public var body: some HTML {
        Form {
            TextField(TodoFields.title, validation)
                .fieldClass("flex-1")
                .labelClass("sr-only")
                .inputClass(
                    "w-full rounded-md border border-slate-300 px-3 py-2 aria-invalid:border-red-500 dark:border-slate-600"
                )
                .errorClass("mt-1 text-sm text-red-600")
            Button { IconLabel("Add", icon: .plus) }
                .type("submit")
                .class("rounded-md bg-indigo-600 px-4 py-2 text-white hover:bg-indigo-500")
        }
        .id("todo-form")
        .hxPost("/todos")
        .hxTarget("#todos")
        .hxSwap(.outerHTML)
        .attribute("hx-swap-oob", "true", when: isOutOfBand)
        .class("mt-4 flex items-start gap-2")
    }
}

/// The to-dos and how many are left. Every change sends this back, and to every open page.
public struct TodoList: HTML {
    public var todos: [Todo]
    /// What the to-dos were searched for, if anything.
    public var query: String

    public init(todos: [Todo], query: String = "") {
        self.todos = todos
        self.query = query
    }

    public var body: some HTML {
        let remaining = todos.count { !$0.isDone }
        let done = todos.count - remaining
        return Div {
            if todos.isEmpty && !query.isEmpty {
                ContentUnavailableView("No results", description: "No to-do matches “\(query)”.")
            } else if todos.isEmpty {
                ContentUnavailableView("Nothing to do yet", description: "Add a to-do above.") {
                    Icon(.listX)
                }
            } else {
                // A delete button on each row: on hover or focus, or by swiping on a phone.
                List(todos) { todo in
                    TodoRow(todo: todo)
                }
                .onDelete(DemoActions.deleteTodo)
                .listStyle(.plain)
            }
            Div {
                Span(remaining == 1 ? "1 item left" : "\(remaining) items left")
                if done > 0 {
                    Button { IconLabel("Clear done (\(done))", icon: .listX) }
                        .type("button")
                        .presents("confirmClear")
                        .class("hover:text-slate-900")
                        .confirmationDialog(
                            "Clear \(done == 1 ? "the done item" : "\(done) done items")?",
                            isPresented: "confirmClear",
                            message: "Every open page loses them too.",
                            confirm: "Clear",
                            role: .destructive,
                            action: DemoActions.clearDone
                        )
                }
            }
            .clientState("confirmClear", false)
            .class("mt-3 flex items-center justify-between text-sm text-slate-500 dark:text-slate-400")
        }
        .id("todos")
        .class("mt-4")
    }
}

/// One to-do: a checkbox, its title and a delete button. Both run server actions,
/// which send the new list to every open page.
struct TodoRow: HTML {
    var todo: Todo

    var body: some HTML {
        Div {
            Input()
                .type("checkbox")
                .checked(todo.isDone)
                .onChange(DemoActions.toggleTodo, todo.id)
                .aria("label", "Done: \(todo.title)")
                .class("size-4 accent-indigo-600")
            Span(todo.title)
                .class("flex-1")
                .class("text-slate-400 line-through", when: todo.isDone)
        }
        .class("flex items-center gap-3")
    }
}
