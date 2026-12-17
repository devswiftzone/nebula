import NebulaVapor
import Testing
import Vapor

/// Counts action runs — one per run, whatever the input — so `total == 0` proves
/// the action never ran, not merely that its inputs summed to zero.
private actor ProbeCounter {
    var total = 0
    func run() { total += 1 }
}

/// An error an authorize check throws, to see the action refused. Its description
/// carries a distinctive marker, so the tests can prove the 403 body omits it.
private struct ProbeAuthError: Error, CustomStringConvertible {
    var description: String { "probe-authorize-failure-9f3ae7" }
}

@Suite struct ActionAuthorizationBoundaryTests {
    @Test func authorizeThrowAfterReadingTheRequestHasNoEffects() async throws {
        let counter = ProbeCounter()
        let guarded: [any ServerAction] = [
            Action(
                "readThenThrow",
                input: Int.self,
                perform: { _, _ in await counter.run() },
                authorize: { context in
                    // Read the real request headers, then fail: the refusal must leave no effects.
                    _ = context.form["value"]
                    _ = header(context.request, "X-Key")
                    throw ProbeAuthError()
                }
            )
        ]
        try await withRoutes(guarded: guarded) { get in
            let htmx = [
                "Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true", "X-Key": "sesame",
            ]
            let refused = try await get.send("POST", "/guarded/readThenThrow", htmx, "value=5")
            #expect(refused.status == 403)
            #expect(await counter.total == 0)
        }
    }

    @Test func thrownAuthorizeErrorKeepsItsCauseAndStillAnswers403() async throws {
        let counter = ProbeCounter()
        let failure = ProbeAuthError()
        let guarded: [any ServerAction] = [
            Action(
                "throwing",
                input: Int.self,
                perform: { _, _ in await counter.run() },
                authorize: { _ in throw failure }
            )
        ]
        // The dispatch guard preserves the authorize error's description in the cause.
        await #expect(throws: ActionError.forbidden(action: "throwing", cause: String(describing: failure))) {
            try await guarded[0].run(value: "5", context: ActionContext(form: [:], htmx: HXRequest { _ in nil }))
        }
        // Over HTTP the cause stays on the server: 403 with no effects, and none of
        // the error's text in the response body.
        try await withRoutes(guarded: guarded) { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            let refused = try await get.send("POST", "/guarded/throwing", htmx, "value=5")
            #expect(refused.status == 403)
            #expect(await counter.total == 0)
            #expect(!refused.body.contains(failure.description))
        }
    }

    @Test func deniedWithInvalidInputIsForbiddenNotInvalidInput() async throws {
        let counter = ProbeCounter()
        let guarded: [any ServerAction] = [
            Action(
                "denied",
                input: Int.self,
                perform: { _, _ in await counter.run() },
                authorize: { _ in false }
            ),
            Action(
                "throwing",
                input: Int.self,
                perform: { _, _ in await counter.run() },
                authorize: { _ in throw ProbeAuthError() }
            ),
        ]
        try await withRoutes(guarded: guarded) { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            // authorize runs before the input converts: a bad value is still 403, not 400.
            let denied = try await get.send("POST", "/guarded/denied", htmx, "value=x")
            #expect(denied.status == 403)
            let thrown = try await get.send("POST", "/guarded/throwing", htmx, "value=x")
            #expect(thrown.status == 403)
            #expect(await counter.total == 0)
        }
    }

    @Test func defaultAllowInvalidInputStillInvalidInput() async throws {
        let counter = ProbeCounter()
        let guarded: [any ServerAction] = [
            Action("plain", input: Int.self) { _, _ in await counter.run() }
        ]
        try await withRoutes(guarded: guarded) { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            let refused = try await get.send("POST", "/guarded/plain", htmx, "value=x")
            #expect(refused.status == 400)
            #expect(await counter.total == 0)
        }
    }
}
