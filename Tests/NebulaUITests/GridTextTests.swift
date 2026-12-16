import NebulaUI
import Testing

private struct Badge: HTML {
    var body: some HTML { Span("New") }
}

@Suite struct GridTests {
    @Test func lazyGrids() {
        #expect(
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160))], spacing: 16) { P("a") }.render()
                == #"<div style="display: grid; grid-template-columns: repeat(auto-fill, minmax(160px, 1fr)); "#
                + #"justify-items: center; column-gap: 8px; row-gap: 16px"><p>a</p></div>"#
        )
        let columns = [
            GridItem(.fixed(80), spacing: 4), GridItem(.flexible()), GridItem(.flexible(minimum: 50, maximum: 200)),
        ]
        #expect(
            LazyVGrid(columns: columns, alignment: .leading) {}.render().contains(
                "grid-template-columns: 80px minmax(10px, 1fr) minmax(50px, 200px); justify-items: start; column-gap: 4px"
            )
        )
        let rows = LazyHGrid(rows: [GridItem(), GridItem()], spacing: 12) {}.render()
        #expect(rows.contains("grid-auto-flow: column; grid-template-rows: minmax(10px, 1fr) minmax(10px, 1fr)"))
        #expect(rows.contains("column-gap: 12px"))
    }

    @Test func tableGrids() {
        let html = Grid(alignment: .leading, horizontalSpacing: 16) {
            GridRow {
                Span("Name"); Span("Ada")
            }
            GridRow(alignment: .top) { Span("Born") }
        }.render()
        #expect(html.hasPrefix(#"<div class="nebula-grid" style="display: table; border-spacing: 16px 8px; "#))
        #expect(html.contains("--nebula-grid-align: start; --nebula-grid-valign: middle"))
        #expect(html.contains(#"<div class="nebula-grid-row" style="display: table-row"><span>Name</span>"#))
        #expect(html.contains(#"style="display: table-row; --nebula-grid-valign: top""#))
        #expect(UIStyles.css.contains(".nebula-grid-row>*{display:table-cell;"))
    }

    @Test func scrollViews() {
        #expect(
            ScrollView { P("a") }.render()
                == #"<div style="overflow-x: hidden; overflow-y: auto; overscroll-behavior: contain"><div><p>a</p></div></div>"#
        )
        let sideways = ScrollView(.horizontal, showsIndicators: false) { P("a") }.frame(height: 100).render()
        #expect(
            sideways.contains(
                "overflow-x: auto; overflow-y: hidden; overscroll-behavior: contain; scrollbar-width: none; height: 100px"
            ))
        #expect(sideways.contains(#"<div style="width: max-content; min-width: 100%"><p>a</p></div>"#))
    }
}

@Suite struct TextModifierTests {
    @Test func lineLimitsAndDecorations() {
        #expect(
            P("Long").lineLimit(2).render()
                == #"<p style="display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; "#
                + #"line-clamp: 2; overflow: hidden">Long</p>"#
        )
        #expect(
            Span("x").underline().strikethrough(color: .red).render()
                == #"<span style="text-decoration-line: underline line-through; text-decoration-color: #ff3b30">x</span>"#
        )
        #expect(Span("x").underline(false).render() == "<span>x</span>")
        #expect(UIStyle().underline().strikethrough().css == "text-decoration-line: underline line-through")
    }

    @Test func spacingAndCase() {
        #expect(
            Span("x").tracking(2).lineSpacing(4).textCase(.uppercase).monospacedDigit().textSelection(.disabled)
                .render()
                == #"<span style="letter-spacing: 2px; line-height: calc(1.2em + 4px); text-transform: uppercase; "#
                + #"font-variant-numeric: tabular-nums; user-select: none">x</span>"#
        )
        #expect(UIStyle().textCase(nil).css == "text-transform: none")
        #expect(UIStyle().monospaced().css.hasPrefix("font-family: ui-monospace"))
    }

    @Test func layout() {
        #expect(
            Div {}.padding(EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)).render()
                == #"<div style="padding-top: 1px; padding-inline-start: 2px; padding-bottom: 3px; padding-inline-end: 4px"></div>"#
        )
        #expect(Span("x").fixedSize().render().contains("flex-shrink: 0; width: max-content; max-width: none"))
        #expect(Span("x").layoutPriority(1).render() == #"<span style="flex-shrink: 0">x</span>"#)
        #expect(Badge().hidden().render() == #"<div style="visibility: hidden"><span>New</span></div>"#)
    }
}

@Suite struct AccessibilityTests {
    @Test func labelsAndTraits() {
        #expect(
            Div {}.accessibilityLabel("Chart").accessibilityHint("Shows sales").accessibilityValue("60 percent")
                .render()
                == #"<div aria-label="Chart" aria-description="Shows sales" aria-valuetext="60 percent"></div>"#
        )
        #expect(Span("★").accessibilityHidden().render() == #"<span aria-hidden="true">★</span>"#)
        #expect(Span("★").accessibilityHidden(false).render() == "<span>★</span>")
        #expect(
            Div {}.accessibilityAddTraits([.isButton, .isSelected]).render()
                == #"<div role="button" tabindex="0" aria-selected="true"></div>"#
        )
        #expect(Div {}.accessibilityAddTraits(.isHeader).render() == #"<div role="heading" aria-level="2"></div>"#)
        #expect(Div {}.accessibilityHeading(9).render() == #"<div role="heading" aria-level="6"></div>"#)
    }

    @Test func iconLabels() {
        let label = IconLabel("Settings", image: "/gear.svg").render()
        #expect(label.hasPrefix(#"<span style="display: inline-flex; align-items: center; gap: 0.4em">"#))
        #expect(
            label.contains(
                #"<span aria-hidden="true" style="display: inline-flex; flex: none"><img src="/gear.svg" alt=""#))
        #expect(label.hasSuffix("<span>Settings</span></span>"))

        #expect(!IconLabel("Settings", image: "/gear.svg").labelStyle(.titleOnly).render().contains("<img"))
        let iconOnly = IconLabel("Settings") { Span("⚙") }.labelStyle(.iconOnly).render()
        #expect(iconOnly.contains(#"<span style="position: absolute; width: 1px; height: 1px"#))
        #expect(iconOnly.contains(">Settings</span>"))
    }
}
