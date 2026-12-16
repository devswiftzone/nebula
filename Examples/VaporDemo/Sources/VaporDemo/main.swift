import DemoPages
import NebulaVapor
import Vapor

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
    return HTMLResponse { TodoList(todos: list) }
}

var env = try Environment.detect()
try LoggingSystem.bootstrap(from: &env)
let app = try await Application.make(env)

app.serveNebulaScripts()
app.serveLive()

app.get { _ in
    let page = HomePage(count: await counter.count, todos: await todos.all)
    return HTMLResponse { page }
}

app.post("counter", "increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }  // every open page
    return HTMLResponse { Counter(count: count) }
}

app.post("todos") { req in
    let validation = FormValidation(try await req.formValues(), fields: TodoFields.all)
    guard validation.isValid, let title = validation.value(for: TodoFields.title) else {
        // The form comes back with its errors, in place of the one that was sent.
        let htmx = HXResponse().retarget("#todo-form").reswap(.outerHTML)
        return HTMLResponse(status: .unprocessableEntity, htmx: htmx) { TodoForm(validation) }
    }
    let list = await todos.add(title: title)
    await LiveHub.shared.send(.todos) { TodoList(todos: list) }
    return HTMLResponse {
        TodoList(todos: list)
        TodoForm(outOfBand: true)  // an empty form, without old errors
    }
}

app.post("todos", ":id", "toggle") { req in
    let id = try req.parameters.require("id", as: Int.self)
    return await listChanged(await todos.toggle(id: id))
}

app.delete("todos", ":id") { req in
    let id = try req.parameters.require("id", as: Int.self)
    return await listChanged(await todos.delete(id: id))
}

app.post("todos", "clear-done") { _ in
    await listChanged(await todos.clearDone())
}

do {
    try await app.execute()
} catch {
    app.logger.report(error: error)
    try? await app.asyncShutdown()
    throw error
}
try await app.asyncShutdown()
