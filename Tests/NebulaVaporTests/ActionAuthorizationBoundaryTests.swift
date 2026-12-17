import NebulaVapor
import Testing
import Vapor

/// Counts the action runs, so the probes can prove a refusal left no effects.
private actor ProbeCounter {
    var total = 0
    func add(_ amount: Int) { total += amount }
}

/// An error an authorize check throws, to see the action refused.
private struct ProbeAuthError: Error {}

@Suite struct ActionAuthorizationBoundaryTests {
    @Test func authorizeThrowAfterReadingTheRequestHasNoEffects() async throws {
        let counter = ProbeCounter()
        let guarded: [any ServerAction] = [
            Action(
                "readThenThrow",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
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

    @Test func deniedWithInvalidInputIsForbiddenNotInvalidInput() async throws {
        let counter = ProbeCounter()
        let guarded: [any ServerAction] = [
            Action(
                "denied",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
                authorize: { _ in false }
            ),
            Action(
                "throwing",
                input: Int.self,
                perform: { amount, _ in await counter.add(amount) },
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
            Action("plain", input: Int.self) { amount, _ in await counter.add(amount) }
        ]
        try await withRoutes(guarded: guarded) { get in
            let htmx = ["Content-Type": "application/x-www-form-urlencoded", "HX-Request": "true"]
            let refused = try await get.send("POST", "/guarded/plain", htmx, "value=x")
            #expect(refused.status == 400)
            #expect(await counter.total == 0)
        }
    }
}
