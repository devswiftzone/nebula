import Nebula
import Testing

/// Records what actions did, so tests can check it.
private actor Log {
    var entries: [String] = []
    func add(_ entry: String) { entries.append(entry) }
}

private func context(_ form: FormValues = [:]) -> ActionContext {
    ActionContext(form: form, htmx: HXRequest { _ in nil })
}

@Suite struct ActionsTests {
    @Test func registryRunsActionsByName() async throws {
        let log = Log()
        let registry = ActionRegistry([
            Action("ping") { _ in await log.add("ping") },
            Action("toggle", input: Int.self) { id, _ in await log.add("toggle \(id)") },
        ])
        #expect(registry.names == ["ping", "toggle"])

        let ping = try await registry.run("ping", context: context())
        #expect(ping?.status == 204 && ping?.bytes == nil)
        _ = try await registry.run("toggle", context: context(["value": "3"]))
        #expect(await log.entries == ["ping", "toggle 3"])

        #expect(try await registry.run("missing", context: context()) == nil)
    }

    @Test func inputsMustConvert() async {
        let registry = ActionRegistry([Action("toggle", input: Int.self) { _, _ in }])
        await #expect(throws: ActionError.invalidInput(action: "toggle", value: "x")) {
            try await registry.run("toggle", context: context(["value": "x"]))
        }
    }

    @Test func actionsCanAnswerWithHTML() async throws {
        let echo = Action(responding: "echo") { context in
            .html(status: 422, htmx: HXResponse().reswap(.outerHTML)) { P(context.form["name"] ?? "") }
        }
        let result = try await echo.run(value: nil, context: context(["name": "<Ada>"]))
        #expect(result.status == 422)
        #expect(result.bytes.map { String(decoding: $0, as: UTF8.self) } == "<p>&lt;Ada&gt;</p>")
        #expect(result.htmx.headers.contains { $0.name == "HX-Reswap" })
    }

    @Test func contextsCarryTheServersRequest() {
        let context = ActionContext(form: [:], htmx: HXRequest { _ in nil }, request: 42)
        #expect(context.underlyingRequest(as: Int.self) == 42)
        #expect(context.underlyingRequest(as: String.self) == nil)
        #expect(ActionContext(form: [:], htmx: HXRequest { _ in nil }).underlyingRequest(as: Int.self) == nil)
    }

    @Test func actionsKnowTheirPath() {
        let action = Action("todo.delete", input: Int.self) { _, _ in }
        #expect(action.path() == "/_nebula/actions/todo.delete")
        #expect(action.path(basePath: "/actions/") == "/actions/todo.delete")
    }
}
