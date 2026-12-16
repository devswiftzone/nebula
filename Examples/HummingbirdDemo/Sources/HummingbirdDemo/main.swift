import DemoPages
import Hummingbird
import NebulaHummingbird

/// The counter's value, shared by every request.
actor CounterStore {
    private(set) var count = 0

    func increment() -> Int {
        count += 1
        return count
    }
}

let counter = CounterStore()
let router = Router()

router.serveNebulaScripts()

router.get("/") { _, _ in
    HTMLResponse(HomePage(count: await counter.count))
}

router.post("/counter/increment") { _, _ in
    HTMLResponse(Counter(count: await counter.increment()))
}

let app = Application(
    router: router,
    configuration: .init(address: .hostname("127.0.0.1", port: 8080))
)
try await app.runService()
