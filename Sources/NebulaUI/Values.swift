@_exported import Nebula

/// A CSS length. Number literals are pixels: `.padding(12)` is `12px`.
public struct Length: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral,
    CustomStringConvertible
{
    /// The length in CSS, such as `12px` or `1.5rem`.
    public let css: String

    /// A length written in CSS, such as `calc(100% - 2rem)`.
    public init(css: String) {
        self.css = css
    }

    public init(integerLiteral value: Int) {
        self = .px(Double(value))
    }

    public init(floatLiteral value: Double) {
        self = .px(value)
    }

    /// Pixels.
    public static func px(_ value: Double) -> Length { Length(css: format(value) + "px") }
    /// Multiples of the root font size.
    public static func rem(_ value: Double) -> Length { Length(css: format(value) + "rem") }
    /// Multiples of the element's font size.
    public static func em(_ value: Double) -> Length { Length(css: format(value) + "em") }
    /// A percentage of the container.
    public static func percent(_ value: Double) -> Length { Length(css: format(value) + "%") }
    /// All the space the container offers, as in `.frame(maxWidth: .infinity)`.
    public static let infinity = Length(css: "100%")

    public var description: String { css }
}

/// Writes a number without a trailing `.0`.
func format(_ value: Double) -> String {
    let text = String(value)
    return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
}

/// The edges of a box, for `padding(_:_:)`.
///
/// Leading and trailing follow the writing direction: in a right-to-left page,
/// leading is the right edge.
public struct Edge: Sendable {
    /// A set of edges.
    public struct Set: OptionSet, Sendable, Hashable {
        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        /// The top edge.
        public static let top = Set(rawValue: 1)
        /// The leading edge: left in left-to-right text.
        public static let leading = Set(rawValue: 2)
        /// The bottom edge.
        public static let bottom = Set(rawValue: 4)
        /// The trailing edge: right in left-to-right text.
        public static let trailing = Set(rawValue: 8)
        /// The leading and trailing edges.
        public static let horizontal: Set = [.leading, .trailing]
        /// The top and bottom edges.
        public static let vertical: Set = [.top, .bottom]
        /// Every edge.
        public static let all: Set = [.horizontal, .vertical]
    }
}

/// Where children sit across a vertical stack.
public enum HorizontalAlignment: Sendable, Hashable {
    /// At the leading edge.
    case leading
    /// In the middle.
    case center
    /// At the trailing edge.
    case trailing

    var flex: String {
        switch self {
        case .leading: "flex-start"
        case .center: "center"
        case .trailing: "flex-end"
        }
    }

    var grid: String {
        switch self {
        case .leading: "start"
        case .center: "center"
        case .trailing: "end"
        }
    }
}

/// Where children sit across a horizontal stack.
public enum VerticalAlignment: Sendable, Hashable {
    /// At the top.
    case top
    /// In the middle.
    case center
    /// At the bottom.
    case bottom
    /// Along the first line of text.
    case firstTextBaseline

    var flex: String {
        switch self {
        case .top: "flex-start"
        case .center: "center"
        case .bottom: "flex-end"
        case .firstTextBaseline: "baseline"
        }
    }

    var grid: String {
        switch self {
        case .top: "start"
        case .center: "center"
        case .bottom: "end"
        case .firstTextBaseline: "baseline"
        }
    }
}

/// Where content sits in both directions, for ``ZStack`` and frames.
public struct Alignment: Sendable, Hashable {
    /// The horizontal part.
    public var horizontal: HorizontalAlignment
    /// The vertical part.
    public var vertical: VerticalAlignment

    /// Creates an alignment from its parts.
    public init(horizontal: HorizontalAlignment, vertical: VerticalAlignment) {
        self.horizontal = horizontal
        self.vertical = vertical
    }

    public static let topLeading = Alignment(horizontal: .leading, vertical: .top)
    public static let top = Alignment(horizontal: .center, vertical: .top)
    public static let topTrailing = Alignment(horizontal: .trailing, vertical: .top)
    public static let leading = Alignment(horizontal: .leading, vertical: .center)
    public static let center = Alignment(horizontal: .center, vertical: .center)
    public static let trailing = Alignment(horizontal: .trailing, vertical: .center)
    public static let bottomLeading = Alignment(horizontal: .leading, vertical: .bottom)
    public static let bottom = Alignment(horizontal: .center, vertical: .bottom)
    public static let bottomTrailing = Alignment(horizontal: .trailing, vertical: .bottom)
}

/// How lines of text line up.
public enum TextAlignment: String, Sendable, Hashable {
    /// Along the leading edge.
    case leading = "start"
    /// In the middle.
    case center
    /// Along the trailing edge.
    case trailing = "end"
}

/// A color, for backgrounds, text and borders. A color is also a view that fills
/// its container, which is handy in a ``ZStack``.
///
/// ```swift
/// Text("Hi").foregroundStyle(.white).background(.blue)
/// ZStack { Color.indigo; Text("Over the color") }
/// ```
public struct Color: Sendable, Hashable, HTML {
    /// The color in CSS.
    public let css: String

    /// A color written in CSS, such as `#1e293b`, `rgb(0 0 0 / 0.5)` or `tomato`.
    public init(_ css: String) {
        self.css = css
    }

    /// A color from red, green and blue between 0 and 1.
    public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {
        func channel(_ value: Double) -> String { format((min(max(value, 0), 1) * 255).rounded()) }
        let alpha = opacity < 1 ? " / " + format(min(max(opacity, 0), 1)) : ""
        css = "rgb(\(channel(red)) \(channel(green)) \(channel(blue))\(alpha))"
    }

    /// This color, partly transparent: 0 is invisible, 1 unchanged.
    public func opacity(_ opacity: Double) -> Color {
        let percent = format((min(max(opacity, 0), 1) * 100).rounded())
        return Color("color-mix(in srgb, \(css) \(percent)%, transparent)")
    }

    public static let black = Color("#000000")
    public static let white = Color("#ffffff")
    public static let gray = Color("#8e8e93")
    public static let red = Color("#ff3b30")
    public static let orange = Color("#ff9500")
    public static let yellow = Color("#ffcc00")
    public static let green = Color("#34c759")
    public static let mint = Color("#00c7be")
    public static let teal = Color("#30b0c7")
    public static let cyan = Color("#32ade6")
    public static let blue = Color("#007aff")
    public static let indigo = Color("#5856d6")
    public static let purple = Color("#af52de")
    public static let pink = Color("#ff2d55")
    public static let brown = Color("#a2845e")
    /// No color.
    public static let clear = Color("transparent")
    /// The color of the surrounding text.
    public static let primary = Color("currentColor")
    /// The color of the surrounding text, lighter.
    public static let secondary = Color("color-mix(in srgb, currentColor 60%, transparent)")

    /// As a view, a color fills its container.
    public var body: some HTML {
        Div {}.attribute("style", "background-color: \(css); align-self: stretch; justify-self: stretch")
    }
}

/// A text style: size, weight and family.
public struct Font: Sendable, Hashable {
    /// How heavy the strokes are.
    public enum Weight: Int, Sendable, Hashable {
        case ultraLight = 100
        case thin = 200
        case light = 300
        case regular = 400
        case medium = 500
        case semibold = 600
        case bold = 700
        case heavy = 800
        case black = 900
    }

    /// The family of the typeface.
    public enum Design: Sendable, Hashable {
        /// The system's sans serif.
        case `default`
        /// A serif face.
        case serif
        /// A face whose letters all have the same width.
        case monospaced
        /// The system's rounded face, where there is one.
        case rounded

        var css: String? {
            switch self {
            case .default: nil
            case .serif: "ui-serif, Georgia, serif"
            case .monospaced: "ui-monospace, SFMono-Regular, Menlo, monospace"
            case .rounded: "ui-rounded, system-ui, sans-serif"
            }
        }
    }

    /// The size, in pixels.
    public var size: Double
    /// The weight.
    public var weight: Weight
    /// The family.
    public var design: Design

    /// A font of this size, weight and family.
    public static func system(size: Double, weight: Weight = .regular, design: Design = .default) -> Font {
        Font(size: size, weight: weight, design: design)
    }

    public static let largeTitle = Font(size: 34, weight: .regular, design: .default)
    public static let title = Font(size: 28, weight: .regular, design: .default)
    public static let title2 = Font(size: 22, weight: .regular, design: .default)
    public static let title3 = Font(size: 20, weight: .regular, design: .default)
    public static let headline = Font(size: 17, weight: .semibold, design: .default)
    public static let body = Font(size: 17, weight: .regular, design: .default)
    public static let callout = Font(size: 16, weight: .regular, design: .default)
    public static let subheadline = Font(size: 15, weight: .regular, design: .default)
    public static let footnote = Font(size: 13, weight: .regular, design: .default)
    public static let caption = Font(size: 12, weight: .regular, design: .default)
    public static let caption2 = Font(size: 11, weight: .regular, design: .default)

    /// This font with another weight.
    public func weight(_ weight: Weight) -> Font {
        var copy = self
        copy.weight = weight
        return copy
    }

    /// This font, bold.
    public func bold() -> Font { weight(.bold) }
}
