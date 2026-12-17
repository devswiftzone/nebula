import HTTPTypes
import Hummingbird
import HummingbirdTesting
import NebulaHummingbird
import Testing

/// Counts action runs — one per run, whatever the input — so `total == 0` proves
/// the action never ran, not merely that its inputs summed to zero.
private actor ProbeCounter {
    var total = 0
    func run() { total += 1 }
}

/// An error an authorize check throws, to see the action refused.
private struct ProbeAuthError: Error {}

/// Runs the guarded actions in an app, in the main suite's makeApp style.
private func makeApp(guarded: [any ServerAction]) -> some ApplicationProtocol {
    let router = Router()
    router.serveActions(guarded, at: "/guarded")
    return Application(router: router)
}

@Suite struct ActionAuthorizationBoundaryTests {
    @Test func authorizeThrowAfterReadingTheRequestHasNoEffects() async throws {
        let counter = ProbeCounter()
        let keyHeader = HTTPField.Name("X-Key")!
        let guarded: [any ServerAction] = [
            Action(
                "readThenThrow",
                input: Int.self,
                perform: { _, _ in await counter.run() },
                authorize: { context in
                    // Read the real request context and header, then fail: no effects may remain.
                    _ = context.requestContext(as: BasicRequestContext.self)
                    _ = context.request.headers[keyHeader]
                    throw ProbeAuthError()
                }
            )
        ]
        try await makeApp(guarded: guarded).test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded",
                HTTPField.Name("HX-Request")!: "true",
                keyHeader: "sesame",
            ]
            let refused = try await client.execute(
                uri: "/guarded/readThenThrow", method: .post, headers: form, body: ByteBuffer(string: "value=5"))
            #expect(refused.status == .forbidden)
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
        // Over HTTP the cause stays on the server: still 403, with no effects.
        try await makeApp(guarded: guarded).test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded", HTTPField.Name("HX-Request")!: "true",
            ]
            let refused = try await client.execute(
                uri: "/guarded/throwing", method: .post, headers: form, body: ByteBuffer(string: "value=5"))
            #expect(refused.status == .forbidden)
            #expect(await counter.total == 0)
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
        try await makeApp(guarded: guarded).test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded", HTTPField.Name("HX-Request")!: "true",
            ]
            func post(_ path: String, _ body: String) async throws -> TestResponse {
                try await client.execute(uri: path, method: .post, headers: form, body: ByteBuffer(string: body))
            }
            // authorize runs before the input converts: a bad value is still 403, not 400.
            let denied = try await post("/guarded/denied", "value=x")
            #expect(denied.status == .forbidden)
            let thrown = try await post("/guarded/throwing", "value=x")
            #expect(thrown.status == .forbidden)
            #expect(await counter.total == 0)
        }
    }

    @Test func defaultAllowInvalidInputStillInvalidInput() async throws {
        let counter = ProbeCounter()
        let guarded: [any ServerAction] = [
            Action("plain", input: Int.self) { _, _ in await counter.run() }
        ]
        try await makeApp(guarded: guarded).test(.router) { client in
            let form: HTTPFields = [
                .contentType: "application/x-www-form-urlencoded", HTTPField.Name("HX-Request")!: "true",
            ]
            let refused = try await client.execute(
                uri: "/guarded/plain", method: .post, headers: form, body: ByteBuffer(string: "value=x"))
            #expect(refused.status == .badRequest)
            #expect(await counter.total == 0)
        }
    }
}
