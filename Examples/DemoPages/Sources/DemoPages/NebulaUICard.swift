import NebulaUI

extension LiveChannel {
    /// The chosen color, which every open copy of the home page shows.
    public static let swatch: LiveChannel = "swatch"
}

/// A color the NebulaUI card offers.
public struct Swatch: Sendable, Equatable {
    public let name: String
    public let color: Color

    /// The color, fading to a lighter shade across.
    public var gradient: LinearGradient {
        LinearGradient(colors: [color, color.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    public static let all = [
        Swatch(name: "Indigo", color: .indigo),
        Swatch(name: "Teal", color: .teal),
        Swatch(name: "Orange", color: .orange),
        Swatch(name: "Pink", color: .pink),
        Swatch(name: "Green", color: .green),
    ]
}

/// The color everyone sees.
public actor SwatchStore {
    public private(set) var current = Swatch.all[0]

    public init() {}

    public var name: String { current.name }

    /// Picks a color by name, or returns `nil` for a name the card does not offer.
    public func pick(_ name: String) -> Swatch? {
        guard let swatch = Swatch.all.first(where: { $0.name == name }) else { return nil }
        current = swatch
        return swatch
    }
}

/// A card written only with NebulaUI: stacks, shapes, gradients, an overlay, a hover
/// style, and buttons that run a server action whose result reaches every page live.
struct NebulaUICard: HTML {
    var swatch: String

    var body: some HTML {
        VStack(alignment: .leading, spacing: 12) {
            H3("NebulaUI").font(.headline)
            P("Stacks, colors and hover styles in Swift. Pick a color: every open page sees it.")
                .font(.subheadline)
                .foregroundStyle(Color("#475569"))
            Live(.swatch) {
                SwatchPreview(swatch: Swatch.all.first { $0.name == swatch } ?? Swatch.all[0])
            }
            .frame(maxWidth: .infinity)
            HStack(spacing: 10) {
                for swatch in Swatch.all {
                    Button {}
                        .type("button")
                        .aria("label", swatch.name)
                        .frame(width: 32, height: 32)
                        .background(swatch.gradient)
                        .clipShape(Circle())
                        .border(.white, width: 2)
                        .shadow(color: Color.black.opacity(0.25), radius: 3, y: 1)
                        .cursor("pointer")
                        .hoverStyle { $0.scaleEffect(1.15) }
                        .onClick(DemoActions.pickSwatch, swatch.name)
                }
            }
        }
        .padding(24)
        .background(.white)
        .cornerRadius(12)
        .border(Color("#e2e8f0"))
        .shadow(color: Color.black.opacity(0.05), radius: 2, y: 1)
    }
}

/// The chosen color, with its name over it.
public struct SwatchPreview: HTML {
    public var swatch: Swatch

    public init(swatch: Swatch) {
        self.swatch = swatch
    }

    public var body: some HTML {
        ZStack(alignment: .bottomLeading) {
            Rectangle().fill(swatch.gradient)
            Span(swatch.name)
                .font(.callout.bold())
                .foregroundStyle(.white)
                .padding(12)
        }
        .frame(height: 96)
        .cornerRadius(10)
        .clipped()
        .overlay(alignment: .topTrailing) {
            // The outer space goes on a wrapper: modifiers on one element share its style.
            Div {
                Span("Live")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.ultraThinMaterial)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .padding(10)
        }
    }
}
