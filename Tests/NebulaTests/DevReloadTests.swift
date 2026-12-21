import Nebula
import NebulaAssets
import Testing

@Suite struct DevReloadTests {
    @Test func rendersTheScriptTag() {
        #expect(
            DevReloadScript().render()
                == #"<script src="/_nebula/nebula-dev-reload-1.js" data-path="/_nebula/dev-reload"></script>"#
        )
        #expect(
            DevReloadScript(basePath: "/assets/", path: "/dev").render()
                == #"<script src="/assets/nebula-dev-reload-1.js" data-path="/dev"></script>"#
        )
    }

    @Test func embedsTheScript() {
        let bytes = NebulaAssets.asset(named: DevReloadScript.fileName)?.bytes ?? []
        let source = String(decoding: bytes, as: UTF8.self)
        #expect(source.contains(DevReload.eventName))
    }

    @Test func sendsTheBootIDFirstAndClosesOnFinish() async {
        let reload = DevReload(bootID: "abc\n", retry: .milliseconds(300))
        let stream = await reload.connect()
        var iterator = stream.makeAsyncIterator()
        let connected = await iterator.next().map { String(decoding: $0, as: UTF8.self) }
        let boot = await iterator.next().map { String(decoding: $0, as: UTF8.self) }
        #expect(connected == ": connected\n\n")
        #expect(boot == "retry: 300\nevent: nebula-boot\ndata: abc\n\n")
        await reload.hub.finishAll()
        let end = await iterator.next()
        #expect(end == nil)
    }

    @Test func eachProcessGetsItsOwnBootID() {
        #expect(DevReload().bootID != DevReload().bootID)
    }
}
