import NebulaUI

/// The demo's state, kept in memory and shared by every request.
public enum DemoState {
    public static let counter = CounterStore()
    public static let todos = TodoStore()
    public static let swatch = SwatchStore()
}

/// The counter's value.
public actor CounterStore {
    public private(set) var count = 0

    public init() {}

    public func increment() -> Int {
        count += 1
        return count
    }
}

/// The server actions the demo pages run. Each changes the demo's state and sends
/// the new HTML to every open page. Both demos serve them with `serveActions`.
public enum DemoActions {
    public static let increment = Action("counter.increment") { _ in
        let count = await DemoState.counter.increment()
        await LiveHub.shared.send(.counter) { Counter(count: count) }
    }

    public static let toggleTodo = Action("todo.toggle", input: Int.self) { id, _ in
        await sendTodos(await DemoState.todos.toggle(id: id))
    }

    public static let deleteTodo = Action("todo.delete", input: Int.self) { id, _ in
        await sendTodos(await DemoState.todos.delete(id: id))
    }

    public static let clearDone = Action("todo.clear-done") { _ in
        await sendTodos(await DemoState.todos.clearDone())
    }

    public static let pickSwatch = Action("swatch.pick", input: String.self) { name, _ in
        guard let swatch = await DemoState.swatch.pick(name) else { return }
        await LiveHub.shared.send(.swatch) { SwatchPreview(swatch: swatch) }
    }

    /// Every action, for `serveActions`.
    public static let all: [any ServerAction] = [increment, toggleTodo, deleteTodo, clearDone, pickSwatch]

    private static func sendTodos(_ todos: [Todo]) async {
        await LiveHub.shared.send(.todos) { TodoList(todos: todos) }
    }
}
