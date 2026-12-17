import Nebula
import NebulaAssets
import Testing

extension LiveChannel {
    fileprivate static let counter: LiveChannel = "counter"
}

/// Reads the next chunk of a live stream as a string.
private func next(_ iterator: inout AsyncStream<[UInt8]>.Iterator) async -> String? {
    await iterator.next().map { String(decoding: $0, as: UTF8.self) }
}

/// Reads every chunk of a live stream until it ends.
private func drain(_ iterator: inout AsyncStream<[UInt8]>.Iterator) async -> [String] {
    var chunks: [String] = []
    while let chunk = await next(&iterator) {
        chunks.append(chunk)
    }
    return chunks
}

@Suite struct LiveTests {
    @Test func rendersRegionsAndConnection() {
        let page = Main {
            Live(.counter) { Span("1") }
        }
        .live()
        #expect(
            page.render()
                == #"<main hx-ext="sse" sse-connect="/_nebula/live"><div sse-swap="counter"><span>1</span></div></main>"#
        )
    }

    @Test func liveKeepsOtherExtensions() {
        #expect(Div {}.hx("ext", "json-enc").live(at: "/events").render().contains(#"hx-ext="json-enc, sse""#))
        #expect(Div {}.hx("ext", "sse").live().render().contains(#"hx-ext="sse""#))
    }

    @Test func channelNamesHaveNoLineBreaks() {
        #expect(LiveChannel("a\nb\r").name == "ab")
    }

    @Test func eventsSplitLines() {
        let event = LiveEvent(.counter) { RawHTML("<p>\nOne\r\nTwo\rThree</p>") }
        #expect(
            String(decoding: event.bytes, as: UTF8.self)
                == "event: counter\ndata: <p>\ndata: One\ndata: Two\ndata: Three</p>\n\n"
        )
    }

    @Test func hubSendsToEveryClient() async {
        let hub = LiveHub(heartbeat: nil)
        var first = await hub.connect().makeAsyncIterator()
        var second = await hub.connect().makeAsyncIterator()
        #expect(await hub.clientCount == 2)
        #expect(await next(&first) == ": connected\n\n")
        #expect(await next(&second) == ": connected\n\n")

        await hub.send(.counter) { Span("2") }
        #expect(await next(&first) == "event: counter\ndata: <span>2</span>\n\n")
        #expect(await next(&second) == "event: counter\ndata: <span>2</span>\n\n")

        await hub.finishAll()
        #expect(await next(&first) == nil)
        #expect(await hub.clientCount == 0)
    }

    @Test func scopedSendReachesOnlyMatchingScope() async {
        let hub = LiveHub(heartbeat: nil)
        var ada = await hub.connect(scope: "ada").makeAsyncIterator()
        var bob = await hub.connect(scope: "bob").makeAsyncIterator()
        var publicClient = await hub.connect().makeAsyncIterator()

        await hub.send(.counter, to: "ada") { Span("A") }
        await hub.finishAll()

        #expect(await drain(&ada) == [": connected\n\n", "event: counter\ndata: <span>A</span>\n\n"])
        // Neither another scope nor a public client receives a scoped send.
        #expect(await drain(&bob) == [": connected\n\n"])
        #expect(await drain(&publicClient) == [": connected\n\n"])
    }

    @Test func unscopedSendNeverReachesScopedClients() async {
        let hub = LiveHub(heartbeat: nil)
        var scoped = await hub.connect(scope: "ada").makeAsyncIterator()
        var publicClient = await hub.connect().makeAsyncIterator()

        await hub.send(.counter) { Span("P") }
        await hub.finishAll()

        #expect(await drain(&scoped) == [": connected\n\n"])
        #expect(await drain(&publicClient) == [": connected\n\n", "event: counter\ndata: <span>P</span>\n\n"])
    }

    @Test func scopesAreIsolated() async {
        let hub = LiveHub(heartbeat: nil)
        var ada = await hub.connect(scope: "ada").makeAsyncIterator()
        var bob = await hub.connect(scope: "bob").makeAsyncIterator()

        await hub.send(.counter, to: "ada") { Span("A") }
        await hub.send(.counter, to: "bob") { Span("B") }
        await hub.finishAll()

        #expect(await drain(&ada) == [": connected\n\n", "event: counter\ndata: <span>A</span>\n\n"])
        #expect(await drain(&bob) == [": connected\n\n", "event: counter\ndata: <span>B</span>\n\n"])
    }

    @Test func scopedSendReachesEveryConnectionOfItsScope() async {
        let hub = LiveHub(heartbeat: nil)
        var adaTab = await hub.connect(scope: "ada").makeAsyncIterator()
        var adaPhone = await hub.connect(scope: "ada").makeAsyncIterator()
        var bob = await hub.connect(scope: "bob").makeAsyncIterator()
        var publicClient = await hub.connect().makeAsyncIterator()

        await hub.send(.counter, to: "ada") { Span("A") }
        await hub.finishAll()

        // One user with two connections: both receive the scoped update.
        let delivered = [": connected\n\n", "event: counter\ndata: <span>A</span>\n\n"]
        #expect(await drain(&adaTab) == delivered)
        #expect(await drain(&adaPhone) == delivered)
        #expect(await drain(&bob) == [": connected\n\n"])
        #expect(await drain(&publicClient) == [": connected\n\n"])
    }

    @Test func heartbeatsReachScopedClients() async {
        let hub = LiveHub(heartbeat: .milliseconds(10))
        var client = await hub.connect(scope: "ada").makeAsyncIterator()
        #expect(await next(&client) == ": connected\n\n")
        #expect(await next(&client) == ": heartbeat\n\n")
        await hub.finishAll()
    }

    @Test func hubSendsHeartbeats() async {
        let hub = LiveHub(heartbeat: .milliseconds(10))
        var client = await hub.connect().makeAsyncIterator()
        #expect(await next(&client) == ": connected\n\n")
        #expect(await next(&client) == ": heartbeat\n\n")
        await hub.finishAll()
    }

    @Test func scriptsIncludeTheSSEExtension() {
        let scripts = NebulaScripts().render()
        let htmx = scripts.firstRange(of: HTMXScript.fileName)
        let sse = scripts.firstRange(of: HTMXSSEScript.fileName)
        #expect(htmx != nil && sse != nil)
        if let htmx, let sse {
            #expect(htmx.lowerBound < sse.lowerBound)  // the extension needs htmx first
        }
        #expect(
            NebulaAssets.asset(named: HTMXSSEScript.fileName)?.bytes.starts(with: Array("(function(){".utf8))
                == true
        )
    }
}
