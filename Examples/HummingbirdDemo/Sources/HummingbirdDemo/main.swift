import DemoPages
import Hummingbird
import NebulaHummingbird

let router = Router()

router.serveNebulaScripts()
router.serveLive()
router.serveActions(DemoActions.all)  // the counter, the to-dos' buttons and the colors

router.get("/") { _, _ in
    HTMLResponse(await HomePage.current())
}
router.get("/guide") { _, _ in
    HTMLResponse(GuidePage())
}
router.get("/settings") { _, _ in
    HTMLResponse(await SettingsPage.current())
}

// Adding a to-do is a route of its own, as it answers with the form and its errors.

router.post("/todos") { request, _ in
    let validation = FormValidation(try await request.formValues(), fields: TodoFields.all)
    guard validation.isValid, let title = validation.value(for: TodoFields.title) else {
        // The form comes back with its errors, in place of the one that was sent.
        let htmx = HXResponse().retarget("#todo-form").reswap(.outerHTML)
        return HTMLResponse(status: .unprocessableContent, htmx: htmx) { TodoForm(validation) }
    }
    let list = await DemoState.todos.add(title: title)
    await LiveHub.shared.send(.todos) { TodoList(todos: list) }
    return HTMLResponse {
        TodoList(todos: list)
        TodoForm(outOfBand: true)  // an empty form, without old errors
    }
}

// PORT picks another port, for example when 8080 is taken.
let port = Environment().get("PORT").flatMap(Int.init) ?? 8080
let app = Application(
    router: router,
    configuration: .init(address: .hostname("127.0.0.1", port: port))
)
try await app.runService()
