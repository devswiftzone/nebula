import Testing

@testable import NebulaUI

@Suite struct ClientStateTests {
    @Test func valuesAreLiterals() {
        #expect(true.javaScriptLiteral == "true")
        #expect(42.javaScriptLiteral == "42")
        #expect(1.5.javaScriptLiteral == "1.5")
        #expect(Double.nan.javaScriptLiteral == "null")
        #expect("it's \\ \n\u{2028}".javaScriptLiteral == #"'it\'s \\ \n\u2028'"#)
    }

    @Test func conditions() {
        #expect(ClientCondition("open").expression == "open")
        #expect(ClientCondition.equals("tab", "billing").expression == "tab === 'billing'")
        #expect(ClientCondition.not("open").and(.isTrue("ready")).expression == "(!(open)) && (ready)")
        #expect(ClientCondition.isTrue("a").or("b").expression == "(a) || (b)")
        #expect(ClientCondition.expression("items.length > 0").expression == "items.length > 0")
    }

    @Test func stateAndEvents() {
        let html = Div {
            Button("More").toggles("open").sets("seen", to: true)
            P("Details").visible(when: "open")
        }
        .clientState("open", false)
        .clientState("seen", false)
        .render()
        #expect(html.hasPrefix(#"<div x-data="{ open: false, seen: false }">"#))
        #expect(html.contains(#"<button x-on:click="open = !open; seen = true">More</button>"#))
        #expect(html.contains(#"<p x-show="open" x-cloak>Details</p>"#))

        #expect(
            Div {}.xData("dropdown()").clientState("open", true).render().contains(
                #"x-data="{ ...(dropdown()), open: true }""#))
        #expect(Div {}.xData("{}").clientState("n", 1).render() == #"<div x-data="{ n: 1 }"></div>"#)
        #expect(
            Button("x").sets("tab", to: "a", on: "mouseenter").render().contains(
                #"x-on:mouseenter="tab = &#39;a&#39;""#))
        #expect(
            Note().clientState("open", false).render().hasPrefix(
                #"<div style="display: contents" x-data="{ open: false }">"#))
    }

    @Test func stylesFollowClientState() {
        let html = Div {}.style(when: .state("open")) { $0.opacity(0.5) }
            .style(when: .state(.equals("tab", "a")).and(.hover)) { $0.opacity(0.8) }
            .render()
        let open = StyleCondition.state("open").rule(for: UIStyle().opacity(0.5))
        #expect(html.contains(".\(open.className){opacity:0.5 !important}"))
        #expect(html.contains("x-bind:class=\"{ &#39;\(open.className)&#39;: open, &#39;n-"))
        #expect(html.contains("&#39;: (tab === &#39;a&#39;) }\""))
        #expect(!html.contains(" class="))
        #expect(open.className != StyleCondition.state("closed").rule(for: UIStyle().opacity(0.5)).className)
    }
}

@Suite struct AnimationTests {
    @Test func transitions() {
        let html = Div {}.visible(when: "open").transition(.opacity).render()
        let hidden = StyleCondition().rule(for: UIStyle().opacity(0))
        #expect(html.contains(".\(hidden.className){opacity:0 !important}"))
        #expect(html.contains(".htmx-added{opacity:0 !important}"))
        #expect(html.contains("@media (prefers-reduced-motion: reduce){.n-"))
        #expect(
            html.contains(
                #"style="transition-property: opacity; transition-duration: 0.2s; transition-timing-function: ease-out""#
            )
        )
        #expect(
            html.contains(
                #"x-transition:enter-start="\#(hidden.className)" x-transition:leave-end="\#(hidden.className)""#))
    }

    @Test func transitionKinds() {
        #expect(Transition.scale.hidden.css == "scale: 0.9")
        #expect(Transition.slide.hidden.css == "translate: -100% 0")
        #expect(Transition.move(edge: .top).hidden.css == "translate: 0 -100%")
        #expect(Transition.move(edge: .trailing).hidden.css == "translate: 100% 0")
        #expect(Transition.offset(y: 8).hidden.css == "translate: 0 8px; opacity: 0")
        #expect(Transition.scale(0.95).combined(with: .opacity).hidden.css == "scale: 0.95; opacity: 0")
        #expect(Div {}.transition(Transition(hidden: UIStyle())).render() == "<div></div>")
    }

    @Test func animations() {
        #expect(
            Div {}.animation(.easeInOut(duration: 0.3).delay(0.1)).render().contains(
                #"style="transition: all 0.3s ease-in-out 0.1s""#))
        #expect(Div {}.animation(.spring()).render().contains("cubic-bezier(0.34, 1.561, 0.64, 1)"))
        #expect(Animation.spring(bounce: 0).timingFunction == "cubic-bezier(0.2, 0, 0, 1)")
        #expect(Div {}.animation(nil).render() == #"<div style="transition: none"></div>"#)
    }
}

@Suite struct TabViewTests {
    @Test func tabs() {
        let html = TabView(id: "settings", selection: "billing") {
            Tab("Profile", value: "profile") { P("Name") }
            Tab("Billing", value: "billing") { P("Card") }
        }.render()
        #expect(
            html.contains(
                #"x-data="{ nebulaTab: &#39;billing&#39;, nebulaTabs: [&#39;profile&#39;, &#39;billing&#39;] }""#))
        #expect(html.contains(#"<div role="tablist" x-on:keydown.arrow-right.prevent="#))
        #expect(
            html.contains(
                #"<button type="button" role="tab" id="settings-tab-1" aria-controls="settings-panel-1" aria-selected="true" tabindex="0""#
            )
        )
        #expect(
            html.contains(#"id="settings-tab-0" aria-controls="settings-panel-0" aria-selected="false" tabindex="-1""#))
        #expect(html.contains(#"x-on:click="nebulaTab = &#39;profile&#39;""#))
        #expect(
            html.contains(
                #"<div role="tabpanel" id="settings-panel-0" aria-labelledby="settings-tab-0" tabindex="0" x-show="nebulaTab === &#39;profile&#39;" style="display: none; padding-top: 12px"><p>Name</p></div>"#
            )
        )
        #expect(html.contains(#"x-show="nebulaTab === &#39;billing&#39;" style="padding-top: 12px"><p>Card</p>"#))
    }

    @Test func defaultsAndBuilders() {
        let showExtra = false
        let html = TabView {
            Tab("One") { P("1") }
            if showExtra { Tab("Extra") { P("x") } }
            for name in ["Two", "Three"] { Tab(name) { P(name) } }
        }.render()
        #expect(html.contains("nebulaTab: &#39;0&#39;, nebulaTabs: [&#39;0&#39;, &#39;1&#39;, &#39;2&#39;]"))
        #expect(!html.contains("Extra"))
        #expect(html.contains(#"id="n-"#))
    }
}

private struct Note: HTML {
    var body: some HTML { P("x") }
}
