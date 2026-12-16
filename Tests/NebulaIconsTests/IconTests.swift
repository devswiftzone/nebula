import NebulaIcons
import Testing

extension Icon.Name {
    static let dot = Icon.Name("dot", svg: #"<circle cx="12" cy="12" r="1"/>"#)
}

@Suite struct IconTests {
    @Test func rendersInlineSVG() {
        #expect(
            Icon(.dot).render()
                == #"<svg xmlns="http://www.w3.org/2000/svg" width="1em" height="1em" viewBox="0 0 24 24" fill="none" "#
                + #"stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" "#
                + #"aria-hidden="true" focusable="false"><circle cx="12" cy="12" r="1"/></svg>"#
        )
        let labelled = Icon(.dot, label: "Dot").size(24).strokeWidth(1.5).foregroundStyle(.red).render()
        #expect(labelled.contains(#"width="24px" height="24px""#))
        #expect(labelled.contains(#"stroke-width="1.5""#))
        #expect(labelled.contains(#"role="img" aria-label="Dot""#))
        #expect(!labelled.contains("aria-hidden"))
        #expect(labelled.contains(#"style="color: #ff3b30""#))
        #expect(Icon(.dot).strokeWidth(3).render().contains(#"stroke-width="3""#))
        #expect(Icon.Name.dot.id == "dot")
    }

    @Test func labels() {
        let html = IconLabel("Dot", icon: .dot).render()
        #expect(html.contains(#"<span aria-hidden="true" style="display: inline-flex; flex: none"><svg"#))
        #expect(html.hasSuffix("<span>Dot</span></span>"))
    }
}
