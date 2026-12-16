import NebulaUI
import Testing

private struct Badge: HTML {
    var body: some HTML { Span("New") }
}

@Suite struct LayoutTests {
    @Test func stacks() {
        #expect(
            VStack { P("a") }.render()
                == #"<div style="display: flex; flex-direction: column; align-items: center; gap: 8px"><p>a</p></div>"#
        )
        #expect(
            HStack(alignment: .top, spacing: 12) { P("a") }.render()
                == #"<div style="display: flex; flex-direction: row; align-items: flex-start; gap: 12px"><p>a</p></div>"#
        )
        #expect(
            VStack(alignment: .leading, spacing: .rem(1.5)) {}.render().contains("align-items: flex-start; gap: 1.5rem")
        )
        #expect(
            ZStack(alignment: .bottomTrailing) { Color.red }.render()
                == #"<div class="nebula-zstack" style="display: grid; place-items: end end">"#
                + #"<div style="background-color: #ff3b30; align-self: stretch; justify-self: stretch"></div></div>"#
        )
    }

    @Test func modifiersAddToTheStackStyle() {
        let html = VStack {}.padding().background(.blue).cornerRadius(12).render()
        #expect(
            html == #"<div style="display: flex; flex-direction: column; align-items: center; gap: 8px; "#
                + #"padding: 16px; background-color: #007aff; border-radius: 12px"></div>"#
        )
    }

    @Test func modifiersWrapComponents() {
        #expect(Badge().padding(4).render() == #"<div style="padding: 4px"><span>New</span></div>"#)
        // Later modifiers go on the same wrapper.
        #expect(
            Badge().padding(4).opacity(0.5).render()
                == #"<div style="padding: 4px; opacity: 0.5"><span>New</span></div>"#
        )
    }

    @Test func spacersDividersAndImages() {
        #expect(Spacer().render() == #"<div style="flex: 1 1 0"></div>"#)
        #expect(Spacer(minLength: 8).render() == #"<div style="flex: 1 1 0; min-width: 8px; min-height: 8px"></div>"#)
        #expect(Divider().render().hasPrefix(#"<hr style="align-self: stretch"#))
        #expect(
            Image("/a.png", alt: "A <cat>").resizable().aspectRatio(contentMode: .fill).render()
                == #"<img src="/a.png" alt="A &lt;cat&gt;" style="display: block; max-width: 100%; "#
                + #"width: 100%; height: 100%; object-fit: cover">"#
        )
        #expect(UIStyles().render().hasPrefix("<style>.nebula-zstack>*{grid-area:1/1}"))
    }
}

@Suite struct StyleTests {
    @Test func padding() {
        #expect(UIStyle().padding().css == "padding: 16px")
        #expect(UIStyle().padding(.horizontal, 8).css == "padding-inline: 8px")
        #expect(UIStyle().padding(.vertical, 8).css == "padding-block: 8px")
        #expect(UIStyle().padding([.top, .leading], 4).css == "padding-top: 4px; padding-inline-start: 4px")
    }

    @Test func frames() {
        #expect(UIStyle().frame(width: 100, height: 50).css == "width: 100px; height: 50px")
        #expect(UIStyle().frame(maxWidth: .infinity).css == "max-width: 100%; width: 100%")
        #expect(
            UIStyle().frame(alignment: .topTrailing).css
                == "display: flex; justify-content: flex-end; align-items: flex-start"
        )
    }

    @Test func textAndEffects() {
        #expect(UIStyle().font(.headline).css == "font-size: 17px; font-weight: 600")
        #expect(
            UIStyle().font(.system(size: 14, weight: .bold, design: .monospaced)).css
                == "font-size: 14px; font-weight: 700; font-family: ui-monospace, SFMono-Regular, Menlo, monospace"
        )
        #expect(UIStyle().bold().italic().css == "font-weight: 700; font-style: italic")
        #expect(UIStyle().multilineTextAlignment(.center).css == "text-align: center")
        #expect(UIStyle().offset(x: 4).scaleEffect(1.05).css == "translate: 4px 0px; scale: 1.05")
        #expect(UIStyle().border(.gray, width: 2).css == "border: 2px solid #8e8e93")
        #expect(UIStyle().shadow(radius: 4, y: 2).css.hasPrefix("box-shadow: 0px 2px 4px color-mix("))
        #expect(UIStyle().opacity(2).css == "opacity: 1")
    }

    @Test func settingAPropertyAgainReplacesIt() {
        #expect(UIStyle().padding(4).padding(8).css == "padding: 8px")
    }

    @Test func colors() {
        #expect(Color(red: 1, green: 0.5, blue: 0).css == "rgb(255 128 0)")
        #expect(Color(red: 0, green: 0, blue: 0, opacity: 0.25).css == "rgb(0 0 0 / 0.25)")
        #expect(Color.blue.opacity(0.5).css == "color-mix(in srgb, #007aff 50%, transparent)")
        #expect(Color("tomato").css == "tomato")
        #expect(Length.percent(50).css == "50%")
        #expect(Length(floatLiteral: 1.5).css == "1.5px")
    }
}
