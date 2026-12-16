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
router.serveLive()

router.get("/") { _, _ in
    HTMLResponse(HomePage(count: await counter.count))
}

router.post("/counter/increment") { _, _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }  // every open page
    return HTMLResponse(Counter(count: count))
}

// PORT picks another port, for example when 8080 is taken.
let port = Environment().get("PORT").flatMap(Int.init) ?? 8080
let app = Application(
    router: router,
    configuration: .init(address: .hostname("127.0.0.1", port: port))
)
try await app.runService()
