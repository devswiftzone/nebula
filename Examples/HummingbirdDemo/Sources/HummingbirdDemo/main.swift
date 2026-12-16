import DemoPages
import Hummingbird
import NebulaHummingbird

/// The counter's value, shared by every request.
actor CounterStore {
    private(set) var count = 0

    func increment() -> Int {
        count += 1
        return count
    }
}

let counter = CounterStore()
let todos = TodoStore()

/// Sends the new list to every open page, and back to the client that changed it.
func listChanged(_ list: [Todo]) async -> HTMLResponse {
    await LiveHub.shared.send(.todos) { TodoList(todos: list) }
    return HTMLResponse(TodoList(todos: list))
}
let router = Router()

router.serveNebulaScripts()
router.serveLive()

router.get("/") { _, _ in
    HTMLResponse(HomePage(count: await counter.count, todos: await todos.all))
}

router.post("/counter/increment") { _, _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }  // every open page
    return HTMLResponse(Counter(count: count))
}

router.post("/todos") { request, _ in
    let validation = FormValidation(try await request.formValues(), fields: TodoFields.all)
    guard validation.isValid, let title = validation.value(for: TodoFields.title) else {
        // The form comes back with its errors, in place of the one that was sent.
        let htmx = HXResponse().retarget("#todo-form").reswap(.outerHTML)
        return HTMLResponse(status: .unprocessableContent, htmx: htmx) { TodoForm(validation) }
    }
    let list = await todos.add(title: title)
    await LiveHub.shared.send(.todos) { TodoList(todos: list) }
    return HTMLResponse {
        TodoList(todos: list)
        TodoForm(outOfBand: true)  // an empty form, without old errors
    }
}

router.post("/todos/:id/toggle") { _, context in
    let id = try context.parameters.require("id", as: Int.self)
    return await listChanged(await todos.toggle(id: id))
}

router.delete("/todos/:id") { _, context in
    let id = try context.parameters.require("id", as: Int.self)
    return await listChanged(await todos.delete(id: id))
}

router.post("/todos/clear-done") { _, _ in
    await listChanged(await todos.clearDone())
}

// PORT picks another port, for example when 8080 is taken.
let port = Environment().get("PORT").flatMap(Int.init) ?? 8080
let app = Application(
    router: router,
    configuration: .init(address: .hostname("127.0.0.1", port: port))
)
try await app.runService()
