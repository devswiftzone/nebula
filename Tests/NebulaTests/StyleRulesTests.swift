import Testing

@testable import Nebula

private struct Ruled: HTML {
    var rule: String
    var body: some HTML {
        Span("x").class("n-test").attribute(.styleRule("n-test", rule))
    }
}

extension AttributedHTML {
    fileprivate func attribute(_ attribute: HTMLAttribute) -> Self {
        var copy = self
        copy.attributes.set(attribute)
        return copy
    }
}

@Suite struct StyleRulesTests {
    @Test func fragmentsCarryTheirRules() {
        #expect(
            Ruled(rule: ".n-test:hover{color:red}").render()
                == #"<style data-nebula-styles>.n-test:hover{color:red}</style><span class="n-test">x</span>"#
        )
        #expect(Span("plain").render() == "<span>plain</span>")
    }

    @Test func rulesAreWrittenOnce() {
        let html = Div {
            Ruled(rule: ".a{color:red}")
            Ruled(rule: ".a{color:red}")
            Ruled(rule: ".b{color:blue}")
        }.render()
        #expect(html.hasPrefix("<style data-nebula-styles>.a{color:red}\n.b{color:blue}</style><div>"))
    }

    @Test func documentsPutTheRulesInTheHead() {
        let page = Document(title: "T") { Ruled(rule: ".a{color:red}") }.render()
        #expect(page.contains(#"<title>T</title><style id="nebula-styles">.a{color:red}</style></head>"#))
        #expect(!page.contains("data-nebula-styles"))

        let plain = Document(title: "T") { P("x") }.render()
        #expect(plain.contains("<title>T</title></head>"))
        #expect(!plain.contains("nebula:styles") && !plain.contains("<style"))
    }

    @Test func rulesCannotEndTheStyleElement() {
        let html = Ruled(rule: ".a::after{content:\"</style><script>\"}\n").render()
        #expect(html.hasPrefix(#"<style data-nebula-styles>.a::after{content:"\3c /style>\3c script>"} </style>"#))
    }

    @Test func renderingIntoBytesKeepsWhatIsThere() {
        var bytes = Array("<p>before</p>".utf8)
        Ruled(rule: ".a{color:red}").render(into: &bytes)
        #expect(
            String(decoding: bytes, as: UTF8.self)
                == #"<p>before</p><style data-nebula-styles>.a{color:red}</style><span class="n-test">x</span>"#
        )
    }

    @Test func generatedClassNamesAreStable() {
        #expect(HTMLAttribute.generatedClassName(for: "") == "n-811c9dc5")
        #expect(HTMLAttribute.generatedClassName(for: "a") == "n-e40c292c")
        #expect(HTMLAttribute.generatedClassName(for: "x") != HTMLAttribute.generatedClassName(for: "y"))
    }

    @Test func scriptsIncludeTheRuntime() {
        #expect(NebulaScripts().render().contains(#"<script src="/_nebula/nebula-runtime-1.js" defer></script>"#))
    }
}
