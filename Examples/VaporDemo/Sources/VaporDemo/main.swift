import DemoPages
import NebulaVapor
import Vapor

var env = try Environment.detect()
try LoggingSystem.bootstrap(from: &env)
let app = try await Application.make(env)

app.serveNebulaScripts()
app.serveLive()
app.serveActions(DemoActions.all)  // the counter, the to-dos' buttons and the colors

app.get { _ in
    let page = await HomePage.current()
    return HTMLResponse { page }
}
app.get("guide") { _ in
    HTMLResponse { GuidePage() }
}
app.get("settings") { _ in
    let page = await SettingsPage.current()
    return HTMLResponse { page }
}

// Adding a to-do is a route of its own, as it answers with the form and its errors.

app.post("todos") { req in
    let validation = FormValidation(try await req.formValues(), fields: TodoFields.all)
    guard validation.isValid, let title = validation.value(for: TodoFields.title) else {
        // The form comes back with its errors, in place of the one that was sent.
        let htmx = HXResponse().retarget("#todo-form").reswap(.outerHTML)
        return HTMLResponse(status: .unprocessableEntity, htmx: htmx) { TodoForm(validation) }
    }
    let list = await DemoState.todos.add(title: title)
    await LiveHub.shared.send(.todos) { TodoList(todos: list) }
    return HTMLResponse {
        TodoList(todos: list)
        TodoForm(outOfBand: true)  // an empty form, without old errors
    }
}

do {
    try await app.execute()
} catch {
    app.logger.report(error: error)
    try? await app.asyncShutdown()
    throw error
}
try await app.asyncShutdown()
