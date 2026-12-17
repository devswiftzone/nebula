import NebulaUI

/// The demo's state, kept in memory and shared by every request.
public enum DemoState {
    public static let counter = CounterStore()
    public static let todos = TodoStore()
    public static let swatch = SwatchStore()
    public static let settings = SettingsStore()
    public static let profile = ProfileStore()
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

    /// Answers with the to-dos that match what was typed, for the page that searched.
    /// The other pages, and the next live update, show the whole list.
    public static let searchTodos = Action(responding: "todo.search", input: String.self) { query, _ in
        let query = String(query.trimmingWhitespace).lowercased()
        let todos = await DemoState.todos.all
        let matching = query.isEmpty ? todos : todos.filter { $0.title.lowercased().contains(query) }
        return .html { TodoList(todos: matching, query: query) }
    }

    /// Checks the profile form, and answers with it: with its errors and status 422,
    /// or saved.
    public static let saveProfile = Action(responding: "profile.save") { context in
        let validation = FormValidation(context.form, fields: ProfileFields.all)
        let profile = Profile(validation)
        guard validation.isValid else {
            return .html(status: 422) { ProfileForm(profile: profile, validation: validation) }
        }
        await DemoState.profile.save(profile)
        return .html { ProfileForm(profile: profile, validation: validation, isSaved: true) }
    }

    public static let clearDone = Action("todo.clear-done") { _ in
        await sendTodos(await DemoState.todos.clearDone())
    }

    public static let pickSwatch = Action("swatch.pick", input: String.self) { name, _ in
        guard let swatch = await DemoState.swatch.pick(name) else { return }
        await LiveHub.shared.send(.swatch) { SwatchPreview(swatch: swatch) }
    }

    public static let setNotifications = Action("settings.notifications", input: Bool.self) { isOn, _ in
        await sendSettings(await DemoState.settings.update { $0.notifications = isOn })
    }

    public static let setVolume = Action("settings.volume", input: Double.self) { volume, _ in
        await sendSettings(await DemoState.settings.update { $0.volume = min(max(volume, 0), 100) })
    }

    public static let setFontSize = Action("settings.font-size", input: Int.self) { size, _ in
        await sendSettings(await DemoState.settings.update { $0.fontSize = min(max(size, 12), 24) })
    }

    public static let setTheme = Action("settings.theme", input: String.self) { theme, _ in
        // The page sends the value, so check it is one the picker offers.
        guard Settings.themes.contains(where: { $0.value == theme }) else { return }
        await sendSettings(await DemoState.settings.update { $0.theme = theme })
    }

    public static let setReminder = Action("settings.reminder", input: String.self) { reminder, _ in
        await sendSettings(await DemoState.settings.update { $0.reminder = reminder })
    }

    /// Checks the note form, and answers with it: with its errors and status 422,
    /// or with a saved message.
    public static let saveNote = Action(responding: "note.save") { context in
        let field = FormField("note", label: "Note", kind: .textArea, rules: NoteForm.rules)
        let validation = FormValidation(context.form, fields: [field])
        guard validation.isValid else {
            return .html(status: 422) { NoteForm(validation: validation) }
        }
        return .html { NoteForm(validation: validation, isSaved: true) }
    }

    /// Every action, for `serveActions`.
    public static let all: [any ServerAction] = [
        increment, toggleTodo, deleteTodo, searchTodos, clearDone, pickSwatch, saveProfile,
        setNotifications, setVolume, setFontSize, setTheme, setReminder, saveNote,
    ]

    private static func sendSettings(_ settings: Settings) async {
        await LiveHub.shared.send(.settings) { SettingsCard(settings: settings) }
    }

    private static func sendTodos(_ todos: [Todo]) async {
        await LiveHub.shared.send(.todos) { TodoList(todos: todos) }
    }
}
