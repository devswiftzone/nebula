import Testing

@testable import NebulaUI

private struct Badge: HTML {
    var body: some HTML { Span("New") }
}

@Suite struct GradientTests {
    @Test func linearGradients() {
        #expect(LinearGradient(colors: [.red, .blue]).css == "linear-gradient(to bottom, #ff3b30 0%, #007aff 100%)")
        #expect(
            LinearGradient(colors: [.red, .blue], startPoint: .topLeading, endPoint: .bottomTrailing).css
                .hasPrefix("linear-gradient(to bottom right, ")
        )
        #expect(
            LinearGradient(colors: [.red, .blue], startPoint: .trailing, endPoint: .leading).css.contains("to left"))
        // Points that are not opposite edges become an angle, clockwise from the top.
        #expect(
            LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .topTrailing).css
                .hasPrefix("linear-gradient(63.43deg, ")
        )
        #expect(
            LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .center).css
                .hasPrefix("linear-gradient(180deg, ")
        )
        let stops = LinearGradient(
            stops: [.init(color: .red, location: 0.25), .init(color: .blue, location: 1)],
            startPoint: .leading,
            endPoint: .trailing
        )
        #expect(stops.css == "linear-gradient(to right, #ff3b30 25%, #007aff 100%)")
        #expect(Gradient(colors: [.red, .green, .blue]).stops.map(\.location) == [0, 0.5, 1])
    }

    @Test func radialAndAngularGradients() {
        #expect(
            RadialGradient(colors: [.white, .black], startRadius: 10, endRadius: 50).css
                == "radial-gradient(circle 50px at 50% 50%, #ffffff 10px, #000000 50px)"
        )
        #expect(
            AngularGradient(colors: [.red, .blue], center: .topLeading, startAngle: .degrees(45)).css
                == "conic-gradient(from 135deg at 0% 0%, #ff3b30 0%, #007aff 100%)"
        )
        #expect(Angle.radians(Double.pi).degrees == 180)
    }

    @Test func arcTangentsMatchKnownAngles() {
        let cases: [(Double, Double, Double)] = [
            (0, 1, 0), (1, 1, 45), (1, 0, 90), (1, -1, 135), (0, -1, 180), (-1, 1, -45),
        ]
        for (x, y, degrees) in cases {
            let result = Angle.radians(arcTangent2(x, y)).degrees
            #expect(abs(result - degrees) < 0.0001, "atan2(\(x), \(y)) = \(result)")
        }
        #expect(abs(Angle.radians(arcTangent2(2, 1)).degrees - 63.43494882) < 0.0001)
    }
}

@Suite struct ShapesTests {
    @Test func shapesFillTheirFrame() {
        #expect(
            Circle().fill(.red).frame(width: 20, height: 20).render()
                == #"<div style="background: currentColor; border-radius: 50%; align-self: stretch; "#
                + #"justify-self: stretch; box-sizing: border-box; aspect-ratio: 1; background: #ff3b30; "#
                + #"width: 20px; height: 20px"></div>"#
        )
        #expect(Rectangle().render().contains("border-radius: 0"))
        #expect(RoundedRectangle(cornerRadius: .rem(1)).render().contains("border-radius: 1rem"))
        #expect(Capsule().render().contains("border-radius: 9999px"))
        #expect(Ellipse().render().contains("border-radius: 50%") && !Ellipse().render().contains("aspect-ratio"))
    }

    @Test func fillsAndStrokes() {
        #expect(
            RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: [.red, .blue])).render()
                .hasSuffix("background: linear-gradient(to bottom, #ff3b30 0%, #007aff 100%)\"></div>")
        )
        #expect(
            Capsule().stroke(.blue, lineWidth: 2).render().hasSuffix(
                "background: none; border: 2px solid #007aff\"></div>"))
    }

    @Test func clipping() {
        #expect(
            Image("/a.png", alt: "").clipShape(Circle()).render()
                == #"<img src="/a.png" alt="" style="display: block; max-width: 100%; border-radius: 50%; overflow: hidden">"#
        )
        #expect(
            Div {}.clipShape(RoundedRectangle(cornerRadius: 12)).render().contains(
                "border-radius: 12px; overflow: hidden"))
        #expect(Div {}.clipped().render() == #"<div style="overflow: hidden"></div>"#)
    }
}

@Suite struct EffectsTests {
    @Test func filtersAddUp() {
        #expect(
            P("x").padding(4).blur(radius: 2).grayscale(0.5).brightness(0.2).render()
                == #"<p style="padding: 4px; filter: blur(2px) grayscale(0.5) brightness(1.2)">x</p>"#
        )
        #expect(UIStyle().saturation(2).contrast(1.5).css == "filter: saturate(2) contrast(1.5)")
        #expect(Badge().grayscale(1).render() == #"<div style="filter: grayscale(1)"><span>New</span></div>"#)
    }

    @Test func gradientsAndMaterials() {
        #expect(
            Span("Hi").foregroundStyle(LinearGradient(colors: [.pink, .orange])).render().contains(
                "background-clip: text; -webkit-background-clip: text; color: transparent"
            )
        )
        #expect(
            Div {}.background(RadialGradient(colors: [.white, .black], endRadius: 10)).render().contains(
                "background-image: radial-gradient("))
        let frosted = Div {}.background(.ultraThinMaterial).render()
        #expect(
            frosted.contains("background-color: rgb(255 255 255 / 0.35); backdrop-filter: blur(8px) saturate(180%)"))
        #expect(frosted.contains("-webkit-backdrop-filter"))
        // A plain color still picks the color overload.
        #expect(Div {}.background(.blue).render() == #"<div style="background-color: #007aff"></div>"#)
    }

    @Test func transformsAndRatios() {
        #expect(
            P("x").rotationEffect(.degrees(15)).zIndex(2).render() == #"<p style="rotate: 15deg; z-index: 2">x</p>"#)
        #expect(
            Image("/a.png", alt: "").resizable().aspectRatio(contentMode: .fill).render()
                .hasSuffix("width: 100%; height: 100%; object-fit: cover\">")
        )
        #expect(
            Div {}.aspectRatio(16.0 / 9).render() == #"<div style="object-fit: contain; aspect-ratio: 1.7778"></div>"#)
    }

    @Test func overlaysKeepTheViewsSize() {
        #expect(
            Badge().overlay(alignment: .topTrailing) { Span("1") }.render()
                == #"<div class="nebula-zstack" style="display: grid; place-items: stretch"><span>New</span>"#
                + #"<div style="display: grid; place-items: start end; align-self: stretch; justify-self: stretch" "#
                + #"class="nebula-overlay"><span>1</span></div></div>"#
        )
        let background = Span("Sale").padding(8).background { Capsule().fill(.red) }.render()
        #expect(
            background.hasPrefix(
                #"<div class="nebula-zstack" style="display: grid; place-items: stretch">"#
                    + #"<div style="display: grid; place-items: center center"#
            )
        )
        #expect(background.hasSuffix(#"<span style="padding: 8px">Sale</span></div>"#))
        #expect(UIStyles.css.contains(".nebula-overlay{pointer-events:none}"))
    }
}
