import Testing

@testable import NebulaUI

@Suite struct ConditionTests {
    private func rule(_ condition: StyleCondition, _ style: UIStyle) -> String {
        condition.rule(for: style).rule
    }

    @Test func conditionsMakeRules() {
        let red = UIStyle().foregroundStyle(.red)
        let name = { (condition: StyleCondition) in condition.rule(for: red).className }
        #expect(rule(.focusVisible, red) == ".\(name(.focusVisible)):focus-visible{color:#ff3b30 !important}")
        #expect(rule(.compact, red) == "@media (max-width: 639px){.\(name(.compact)){color:#ff3b30 !important}}")
        #expect(rule(.regular, red).hasPrefix("@media (min-width: 640px){"))
        #expect(rule(.dark, red).hasPrefix("@media (prefers-color-scheme: dark){"))
        #expect(rule(.reducedMotion, red).hasPrefix("@media (prefers-reduced-motion: reduce){"))
        #expect(
            rule(.dark.and(.hover), red)
                == "@media (prefers-color-scheme: dark) and (hover: hover){.\(name(.dark.and(.hover))):hover{color:#ff3b30 !important}}"
        )
        #expect(rule(.disabled, red).contains(#":is(:disabled, [aria-disabled="true"]){"#))
        #expect(rule(.custom(selector: ":first-child", media: "print"), red).hasPrefix("@media print{."))
        #expect(name(.hover) != name(.focus))
        #expect(name(.hover) == StyleCondition.hover.rule(for: UIStyle().foregroundStyle(.red)).className)
    }

    @Test func elementsCarryTheirRule() {
        let html = Div {}.padding(24).style(when: .compact) { $0.padding(12) }.render()
        let className = StyleCondition.compact.rule(for: UIStyle().padding(12)).className
        #expect(
            html
                == "<style data-nebula-styles>@media (max-width: 639px){.\(className){padding:12px !important}}</style>"
                + #"<div style="padding: 24px" class="\#(className)"></div>"#
        )
        #expect(Div {}.style(when: .hover) { $0 }.render() == "<div></div>")
        #expect(Badge().style(when: .dark) { $0.opacity(0.8) }.render().contains("<div class=\"n-"))
    }

    @Test func pagesCollectEveryRule() {
        let page = Document(title: "T") {
            Button("A").focusStyle { $0.opacity(0.5) }.pressedStyle { $0.opacity(0.4) }
            Button("B").disabledStyle { $0.opacity(0.3) }.hidden(when: .compact)
        }.render()
        #expect(page.contains(#"<style id="nebula-styles">.n-"#))
        #expect(page.contains(":focus-visible{opacity:0.5 !important}\n.n-"))
        #expect(page.contains(":active{opacity:0.4 !important}"))
        #expect(page.contains("display:none !important"))
        #expect(page.ranges(of: "<style").count == 1)
    }

    @Test func responsiveStacks() {
        let html = HStack { P("a") }.stacksVertically().render()
        #expect(html.contains("@media (max-width: 639px){.n-"))
        #expect(html.contains("{flex-direction:column !important;align-items:stretch !important}}"))
    }

    @Test func colorSchemes() {
        #expect(Color(light: .white, dark: .black).css == "light-dark(#ffffff, #000000)")
        #expect(Color.secondaryLabel.css == "light-dark(rgb(60 60 67 / 0.6), rgb(235 235 245 / 0.6))")
        #expect(Div {}.preferredColorScheme(nil).render() == #"<div style="color-scheme: light dark"></div>"#)
        #expect(Div {}.preferredColorScheme(.dark).render() == #"<div style="color-scheme: dark"></div>"#)
        let page = Document(title: "T") { P("x") }.preferredColorScheme(nil).render()
        #expect(page.contains(#"<body style="color-scheme: light dark">"#))
    }

    @Test func buttonStylesHaveStates() {
        let html = Button("Save").buttonStyle(.borderedProminent).render()
        #expect(html.contains(#":hover:not(:disabled, [aria-disabled="true"]){filter:brightness(1.1) !important}"#))
        #expect(html.contains(#":active:not(:disabled, [aria-disabled="true"]){opacity:0.75 !important}"#))
        #expect(
            html.contains(
                ":focus-visible{outline:2px solid var(--nebula-tint, #007aff) !important;outline-offset:2px !important}"
            ))
        #expect(
            html.contains(
                #":is(:disabled, [aria-disabled="true"]){opacity:0.5 !important;cursor:not-allowed !important}"#))
        #expect(!Button("Plain").buttonStyle(.plain).render().contains(":hover"))
    }
}

private struct Badge: HTML {
    var body: some HTML { Span("New") }
}
