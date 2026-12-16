import Testing

@testable import NebulaUI

private let clear = Action("todos.clear") { _ in }
private let delete = Action("todos.delete", input: Int.self) { _, _ in }

@Suite struct ModalTests {
    @Test func sheets() {
        let html = Button("New").presents("composing")
            .sheet(isPresented: "composing") { P("Form") }
            .render()
        #expect(html.contains(#"<button x-on:click="composing = true">New</button><dialog "#))
        #expect(
            html.contains(#"x-effect="composing ? ($el.open || $el.showModal()) : ($el.open &amp;&amp; $el.close())""#))
        #expect(html.contains(#"x-on:close="composing = false" x-on:click.self="composing = false""#))
        #expect(html.contains(#"<div style="padding: 24px"><p>Form</p></div></dialog>"#))
        #expect(html.contains("::backdrop{background-color:rgb(0 0 0 / 0.4) !important"))
        #expect(!html.contains("role="))
        #expect(html.contains("padding: 0; margin: auto; border: none"))
    }

    @Test func alerts() {
        let html = Div {}.alert("Delete?", isPresented: "asking", message: "It's gone for good.") {
            Button("Delete")
        }.render()
        #expect(html.contains(#"role="alertdialog""#))
        #expect(html.contains("Delete?</h2>"))
        #expect(html.contains("It&#39;s gone for good.</p>"))
        #expect(html.contains(#"x-on:click="asking = false""#) && html.contains(">Cancel</button>"))
        #expect(html.contains(#"x-on:click="if ($event.target.closest(&#39;button&#39;)) asking = false""#))
        #expect(html.contains("<button>Delete</button>"))
    }

    @Test func confirmationDialogsRunActions() {
        let destructive = Div {}.confirmationDialog(
            "Clear?", isPresented: "confirming", confirm: "Clear", role: .destructive, action: clear
        ).render()
        #expect(destructive.contains(#"hx-post="/_nebula/actions/todos.clear""#))
        #expect(destructive.contains("--nebula-tint: #ff3b30"))
        #expect(destructive.contains(">Clear</button>"))

        let withValue = Div {}.confirmationDialog(
            "Delete?", isPresented: "c", confirm: "Delete", action: delete, value: 7
        )
        .render()
        #expect(withValue.contains(#"hx-post="/_nebula/actions/todos.delete""#))
        #expect(withValue.contains("&quot;7&quot;"))
        #expect(!withValue.contains("--nebula-tint: "))
    }
}

@Suite struct NavigationTests {
    @Test func links() {
        #expect(
            NavigationLink("Settings", destination: "/settings").render()
                == ##"<a href="/settings" hx-get="/settings" hx-target="#nebula-navigation" hx-select="#nebula-navigation" "##
                + ##"hx-swap="outerHTML show:window:top" hx-push-url="true" hx-indicator="#nebula-navigation">Settings</a>"##
        )
        let current = NavigationLink(destination: "/", stack: "main") { Span("Home") }.current().render()
        #expect(
            current.contains(##"hx-target="#main""##) && current.contains(#"aria-current="page"><span>Home</span></a>"#)
        )
        #expect(!NavigationLink("x", destination: "/").current(false).render().contains("aria-current"))
        let styled = NavigationLink("x", destination: "/").style(when: .current) { $0.bold() }.render()
        #expect(styled.contains(#"[aria-current="page"]{font-weight:700 !important}"#))
    }

    @Test func stacks() {
        let html = NavigationStack { P("Page") }.render()
        #expect(html.contains(#"<div id="nebula-navigation" style="transition: opacity 0.15s ease" class="n-"#))
        #expect(html.contains(".htmx-request{opacity:0.6 !important}"))
        #expect(NavigationStack(id: "main") {}.render().contains(#"id="main""#))
    }
}
