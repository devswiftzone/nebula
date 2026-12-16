import Nebula
import Testing

@Suite struct RenderingTests {
    @Test func elementsAndText() {
        let html = Div {
            H1("Hello")
            P {
                "Plain "
                Strong("bold")
            }
        }
        #expect(html.render() == "<div><h1>Hello</h1><p>Plain <strong>bold</strong></p></div>")
    }

    @Test func voidElements() {
        #expect(Br().render() == "<br>")
        #expect(Img().src("/a.png").alt("A").render() == #"<img src="/a.png" alt="A">"#)
        #expect(Input().type("checkbox").checked().render() == #"<input type="checkbox" checked>"#)
    }

    @Test func emptyElement() {
        #expect(Div().render() == "<div></div>")
    }

    @Test func escapesTextAndAttributes() {
        let html = P { "<script>alert('x') & \"y\"</script>" }.title(#"a "quoted" <b>"#)
        #expect(
            html.render()
                == #"<p title="a &quot;quoted&quot; &lt;b&gt;">&lt;script&gt;alert(&#39;x&#39;) &amp; &quot;y&quot;&lt;/script&gt;</p>"#
        )
    }

    @Test func rawHTMLIsNotEscaped() {
        #expect(Script { RawHTML("if (a < b) {}") }.render() == "<script>if (a < b) {}</script>")
    }

    @Test func classesAndStylesMerge() {
        let html = Div().class("a").class("b").style("color: red").style("margin: 0").id("x").id("y")
        #expect(html.render() == #"<div class="a b" style="color: red; margin: 0" id="y"></div>"#)
    }

    @Test func conditionalClass() {
        #expect(Li().class("item").class("active", when: false).render() == #"<li class="item"></li>"#)
        #expect(Li().class("item").class("active", when: true).render() == #"<li class="item active"></li>"#)
    }

    @Test func booleanAttributesCanBeRemoved() {
        #expect(Button("Go").disabled().disabled(false).render() == "<button>Go</button>")
    }

    @Test func controlFlow() {
        func list(_ items: [String], showHeader: Bool) -> some HTML {
            Ul {
                if showHeader {
                    Li("Header")
                }
                if items.isEmpty {
                    Li("Empty")
                } else {
                    for item in items {
                        Li(item)
                    }
                }
            }
        }
        #expect(list([], showHeader: false).render() == "<ul><li>Empty</li></ul>")
        #expect(list(["a", "b"], showHeader: true).render() == "<ul><li>Header</li><li>a</li><li>b</li></ul>")
    }

    @Test func forEach() {
        let html = Ol { ForEach(1...3) { Li("\($0)") } }
        #expect(html.render() == "<ol><li>1</li><li>2</li><li>3</li></ol>")
    }

    @Test func components() {
        struct Card: HTML {
            var title: String
            var body: some HTML {
                Article {
                    H2(title)
                }
                .class("card")
            }
        }
        let html = Section {
            Card(title: "One")
            Card(title: "Two")
        }
        #expect(
            html.render()
                == #"<section><article class="card"><h2>One</h2></article><article class="card"><h2>Two</h2></article></section>"#
        )
    }

    @Test func document() {
        let page = Document(title: "Home", lang: "es") {
            Link().rel("stylesheet").href("/app.css")
        } body: {
            Main { "Hi" }
        }
        .class("page")
        #expect(
            page.render()
                == #"<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Home</title><link rel="stylesheet" href="/app.css"></head><body class="page"><main>Hi</main></body></html>"#
        )
    }

    @Test func renderIntoBytesAppends() {
        var bytes = Array("x".utf8)
        P("y").render(into: &bytes)
        #expect(String(decoding: bytes, as: UTF8.self) == "x<p>y</p>")
    }
}
