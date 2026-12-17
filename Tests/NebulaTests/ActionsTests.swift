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

/// An error an authorize check throws, to see the action refused.
private struct AuthError: Error {}

/// An authorize error with a payload, so its description carries more than a type name.
private struct SessionExpired: Error {
    let reason: String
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

    @Test func authorizeFalseStopsTheAction() async {
        let log = Log()
        let registry = ActionRegistry([
            Action(
                "toggle",
                input: Int.self,
                perform: { id, _ in await log.add("toggle \(id)") },
                authorize: { _ in false }
            ),
            Action(responding: "preview", { _ in .html { P("preview") } }, authorize: { _ in false }),
        ])
        await #expect(throws: ActionError.forbidden(action: "toggle", cause: nil)) {
            try await registry.run("toggle", context: context(["value": "3"]))
        }
        // The check runs before the input converts: a bad value is refused, not invalid input.
        await #expect(throws: ActionError.forbidden(action: "toggle", cause: nil)) {
            try await registry.run("toggle", context: context(["value": "x"]))
        }
        await #expect(throws: ActionError.forbidden(action: "preview", cause: nil)) {
            try await registry.run("preview", context: context())
        }
        #expect(await log.entries.isEmpty)
    }

    @Test func authorizeThrowingStopsTheAction() async {
        let log = Log()
        let registry = ActionRegistry([
            Action(
                "toggle",
                input: Int.self,
                perform: { id, _ in await log.add("toggle \(id)") },
                authorize: { _ in throw AuthError() }
            )
        ])
        await #expect(throws: ActionError.forbidden(action: "toggle", cause: String(describing: AuthError()))) {
            try await registry.run("toggle", context: context(["value": "3"]))
        }
        #expect(await log.entries.isEmpty)
    }

    @Test func forbiddenCauseSeparatesPolicyDenialFromThrownError() async {
        let failure = SessionExpired(reason: "session expired")
        let denied = Action("denied", perform: { _ in }, authorize: { _ in false })
        let throwing = Action("throwing", perform: { _ in }, authorize: { _ in throw failure })
        // A deliberate policy denial carries no cause.
        await #expect(throws: ActionError.forbidden(action: "denied", cause: nil)) {
            try await denied.run(value: nil, context: context())
        }
        // A thrown authorize error is preserved as its description, for diagnostics.
        await #expect(throws: ActionError.forbidden(action: "throwing", cause: String(describing: failure))) {
            try await throwing.run(value: nil, context: context())
        }
        // Independently of how String(describing:) renders it, the cause carries the fixture's reason text.
        do {
            _ = try await throwing.run(value: nil, context: context())
            Issue.record("the throwing action should have refused the request")
        } catch ActionError.forbidden(action: _, cause: let cause) {
            #expect(cause?.contains("session expired") == true)
        } catch {
            Issue.record("unexpected error: \(error)")
        }
    }

    @Test func authorizeTrueRunsTheAction() async throws {
        let log = Log()
        let registry = ActionRegistry([
            Action(
                "toggle",
                input: Int.self,
                perform: { id, _ in await log.add("toggle \(id)") },
                authorize: { _ in true }
            ),
            Action("plain", perform: { _ in await log.add("plain") }, authorize: { _ in true }),
            // Without authorize, every request is allowed, as before.
            Action("default") { _ in await log.add("default") },
            Action(
                responding: "echo",
                input: Int.self,
                { id, _ in .html { P("\(id)") } },
                authorize: { _ in true }
            ),
        ])
        _ = try await registry.run("toggle", context: context(["value": "3"]))
        _ = try await registry.run("plain", context: context())
        _ = try await registry.run("default", context: context())
        let echo = try await registry.run("echo", context: context(["value": "7"]))
        #expect(echo?.bytes.map { String(decoding: $0, as: UTF8.self) } == "<p>7</p>")
        #expect(await log.entries == ["toggle 3", "plain", "default"])
    }

    @Test func authorizeReceivesTheActionsContext() async throws {
        let log = Log()
        let registry = ActionRegistry([
            Action(
                "toggle",
                input: Int.self,
                perform: { id, _ in await log.add("toggle \(id)") },
                authorize: { context in
                    context.form["value"] == "3" && context.underlyingRequest(as: Int.self) == 42
                }
            )
        ])
        let withRequest = ActionContext(form: ["value": "3"], htmx: HXRequest { _ in nil }, request: 42)
        _ = try await registry.run("toggle", context: withRequest)
        #expect(await log.entries == ["toggle 3"])
        // The same values without the underlying request are refused.
        await #expect(throws: ActionError.forbidden(action: "toggle", cause: nil)) {
            try await registry.run("toggle", context: context(["value": "3"]))
        }
        #expect(await log.entries == ["toggle 3"])
    }

    @Test func actionsKnowTheirPath() {
        let action = Action("todo.delete", input: Int.self) { _, _ in }
        #expect(action.path() == "/_nebula/actions/todo.delete")
        #expect(action.path(basePath: "/actions/") == "/actions/todo.delete")
    }
}
