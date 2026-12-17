import Nebula
import Testing

/// Records one entry per action run, whatever the input, so an empty log proves
/// a refusal left no effects.
private actor ProbeLog {
    var entries: [String] = []
    func run() { entries.append("ran") }
}

/// An error an authorize check throws, to see the action refused.
private struct ProbeAuthError: Error {}

private func probeContext(_ form: FormValues = [:], request: (any Sendable)? = nil) -> ActionContext {
    ActionContext(form: form, htmx: HXRequest { _ in nil }, request: request)
}

@Suite struct ActionAuthorizationBoundaryTests {
    @Test func authorizeThrowAfterPartialReadHasNoEffects() async {
        let log = ProbeLog()
        let registry = ActionRegistry([
            Action(
                "toggle",
                input: Int.self,
                perform: { _, _ in await log.run() },
                authorize: { context in
                    // Read part of the context, then fail: the refusal must leave no effects.
                    _ = context.form["value"]
                    _ = context.underlyingRequest(as: Int.self)
                    throw ProbeAuthError()
                }
            )
        ])
        await #expect(throws: ActionError.forbidden(action: "toggle", cause: String(describing: ProbeAuthError()))) {
            try await registry.run("toggle", context: probeContext(["value": "3"], request: 42))
        }
        #expect(await log.entries.isEmpty)
    }

    @Test func deniedWithInvalidInputIsForbiddenNotInvalidInput() async {
        let log = ProbeLog()
        let registry = ActionRegistry([
            Action(
                "denied",
                input: Int.self,
                perform: { _, _ in await log.run() },
                authorize: { _ in false }
            ),
            Action(
                "throwing",
                input: Int.self,
                perform: { _, _ in await log.run() },
                authorize: { _ in throw ProbeAuthError() }
            ),
        ])
        // authorize runs before the input converts: a bad value is still forbidden, not invalid input.
        await #expect(throws: ActionError.forbidden(action: "denied", cause: nil)) {
            try await registry.run("denied", context: probeContext(["value": "x"]))
        }
        await #expect(throws: ActionError.forbidden(action: "throwing", cause: String(describing: ProbeAuthError()))) {
            try await registry.run("throwing", context: probeContext(["value": "x"]))
        }
        #expect(await log.entries.isEmpty)
    }

    @Test func defaultAllowInvalidInputStillInvalidInput() async {
        let registry = ActionRegistry([Action("plain", input: Int.self) { _, _ in }])
        await #expect(throws: ActionError.invalidInput(action: "plain", value: "x")) {
            try await registry.run("plain", context: probeContext(["value": "x"]))
        }
    }
}
