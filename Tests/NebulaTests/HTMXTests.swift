import Nebula
import NebulaAssets
import Testing

@Suite struct HTMXTests {
    @Test func requestAttributes() {
        let html = Button("Save")
            .hxPost("/todos")
            .hxTarget(.closest("li"))
            .hxSwap(.outerHTML)
            .hxConfirm("Sure?")
        #expect(
            html.render()
                == #"<button hx-post="/todos" hx-target="closest li" hx-swap="outerHTML" hx-confirm="Sure?">Save</button>"#
        )
    }

    @Test func swapModifiers() {
        let swap = HXSwap.beforeEnd.swap(.seconds(1)).settle(.milliseconds(200)).scroll(.bottom)
        #expect(swap.description == "beforeend swap:1000ms settle:200ms scroll:bottom")
        #expect(HXSwap.innerHTML.show(.top, of: "#main").description == "innerHTML show:#main:top")
    }

    @Test func triggers() {
        let html = Input().name("q").hxGet("/search").hxTrigger(
            .event("input").changed().delay(.milliseconds(300)),
            .event("keyup", filter: "key=='Enter'"),
            .every(.seconds(5))
        )
        #expect(
            html.render()
                == #"<input name="q" hx-get="/search" hx-trigger="input changed delay:300ms, keyup[key==&#39;Enter&#39;], every 5000ms">"#
        )
    }

    @Test func valuesAreJSON() {
        let html = Div().hxVals(["b": "2", "a": "say \"hi\""])
        #expect(
            html.render()
                == #"<div hx-vals="{&quot;a&quot;:&quot;say \&quot;hi\&quot;&quot;,&quot;b&quot;:&quot;2&quot;}"></div>"#
        )
    }

    @Test func eventsAndFlags() {
        let html = Form {}
            .hxOn("htmx:after-request", "this.reset()")
            .hxBoost()
            .hxPreserve()
            .hxExt("json-enc", "preload")
        #expect(
            html.render()
                == #"<form hx-on:htmx:after-request="this.reset()" hx-boost="true" hx-preserve hx-ext="json-enc,preload"></form>"#
        )
    }

    @Test func readsRequestHeaders() {
        let headers = ["HX-Request": "true", "HX-Target": "list", "HX-Trigger-Name": "q"]
        let request = HXRequest { headers[$0] }
        #expect(request.isRequest)
        #expect(!request.isBoosted)
        #expect(request.target == "list")
        #expect(request.triggerName == "q")
        #expect(request.prompt == nil)
    }

    @Test func buildsResponseHeaders() {
        let response = HXResponse()
            .trigger("saved", "refresh")
            .retarget("#errors")
            .reswap(.innerHTML)
            .trigger("only-this")
        let headers = response.headers.map { "\($0.name): \($0.value)" }
        #expect(headers == ["HX-Retarget: #errors", "HX-Reswap: innerHTML", "HX-Trigger: only-this"])
    }

    @Test func scriptsPointAtEmbeddedAssets() {
        #expect(HTMXScript().render() == #"<script src="/_nebula/htmx-\#(HTMXScript.version).min.js"></script>"#)
        #expect(
            NebulaScripts(basePath: "/assets/").render().contains(
                #"src="/assets/alpine-\#(AlpineScript.version).min.js" defer"#)
        )
        #expect(NebulaAssets.asset(named: HTMXScript.fileName)?.bytes.starts(with: Array("var htmx".utf8)) == true)
        #expect(NebulaAssets.asset(named: AlpineScript.fileName)?.bytes.isEmpty == false)
        #expect(NebulaAssets.asset(named: "missing.js") == nil)
    }
}
