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

var env = try Environment.detect()
try LoggingSystem.bootstrap(from: &env)
let app = try await Application.make(env)

app.serveNebulaScripts()
app.serveLive()

app.get { _ in
    let count = await counter.count
    return HTMLResponse { HomePage(count: count) }
}

app.post("counter", "increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }  // every open page
    return HTMLResponse { Counter(count: count) }
}

do {
    try await app.execute()
} catch {
    app.logger.report(error: error)
    try? await app.asyncShutdown()
    throw error
}
try await app.asyncShutdown()
