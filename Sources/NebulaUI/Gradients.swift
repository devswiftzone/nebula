/// An angle, for rotations and gradients.
public struct Angle: Sendable, Hashable {
    /// The angle in degrees.
    public var degrees: Double

    /// An angle in degrees.
    public init(degrees: Double) {
        self.degrees = degrees
    }

    /// An angle in degrees.
    public static func degrees(_ degrees: Double) -> Angle { Angle(degrees: degrees) }
    /// An angle in radians.
    public static func radians(_ radians: Double) -> Angle { Angle(degrees: radians * 180 / Double.pi) }
    /// No angle.
    public static let zero = Angle(degrees: 0)

    /// The angle in radians.
    public var radians: Double { degrees * Double.pi / 180 }

    var css: String { format((degrees * 100).rounded() / 100) + "deg" }
}

/// A point in a view, from (0, 0) at the top leading corner to (1, 1) at the
/// bottom trailing one.
public struct UnitPoint: Sendable, Hashable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = UnitPoint(x: 0, y: 0)
    public static let center = UnitPoint(x: 0.5, y: 0.5)
    public static let top = UnitPoint(x: 0.5, y: 0)
    public static let bottom = UnitPoint(x: 0.5, y: 1)
    public static let leading = UnitPoint(x: 0, y: 0.5)
    public static let trailing = UnitPoint(x: 1, y: 0.5)
    public static let topLeading = UnitPoint(x: 0, y: 0)
    public static let topTrailing = UnitPoint(x: 1, y: 0)
    public static let bottomLeading = UnitPoint(x: 0, y: 1)
    public static let bottomTrailing = UnitPoint(x: 1, y: 1)

    /// The point as a CSS position, such as `50% 0%`.
    var css: String { "\(percent(x)) \(percent(y))" }

    /// The side or corner, as in `to bottom right`, for an edge or corner point.
    var side: String? {
        let horizontal: String? = x == 0 ? "left" : x == 1 ? "right" : x == 0.5 ? "" : nil
        let vertical: String? = y == 0 ? "top" : y == 1 ? "bottom" : y == 0.5 ? "" : nil
        guard let horizontal, let vertical, !(horizontal.isEmpty && vertical.isEmpty) else { return nil }
        return [vertical, horizontal].filter { !$0.isEmpty }.joined(separator: " ")
    }
}

private func percent(_ value: Double) -> String {
    format((value * 1000).rounded() / 10) + "%"
}

/// Colors at points along a gradient.
public struct Gradient: Sendable, Hashable {
    /// A color at a point along the gradient, from 0 at the start to 1 at the end.
    public struct Stop: Sendable, Hashable {
        public var color: Color
        public var location: Double

        public init(color: Color, location: Double) {
            self.color = color
            self.location = location
        }
    }

    /// The stops, in order.
    public var stops: [Stop]

    /// A gradient through `stops`.
    public init(stops: [Stop]) {
        self.stops = stops
    }

    /// A gradient through `colors`, spaced evenly.
    public init(colors: [Color]) {
        let last = Double(max(colors.count - 1, 1))
        stops = colors.enumerated().map { Stop(color: $0.element, location: Double($0.offset) / last) }
    }

    /// The stops in CSS, each at a percentage.
    func css(at position: (Double) -> String = percent) -> String {
        stops.map { "\($0.color.css) \(position($0.location))" }.joined(separator: ", ")
    }
}

/// A fill that blends colors: a ``LinearGradient``, ``RadialGradient`` or
/// ``AngularGradient``, for `background`, `foregroundStyle` and shapes' `fill`.
public protocol UIGradient: Sendable {
    /// The gradient as a CSS image, such as `linear-gradient(…)`.
    var css: String { get }
}

/// Colors that blend along a line.
///
/// ```swift
/// Div {}.background(LinearGradient(colors: [.indigo, .pink], startPoint: .topLeading, endPoint: .bottomTrailing))
/// ```
public struct LinearGradient: UIGradient, Hashable {
    public var gradient: Gradient
    public var startPoint: UnitPoint
    public var endPoint: UnitPoint

    public init(gradient: Gradient, startPoint: UnitPoint = .top, endPoint: UnitPoint = .bottom) {
        self.gradient = gradient
        self.startPoint = startPoint
        self.endPoint = endPoint
    }

    public init(colors: [Color], startPoint: UnitPoint = .top, endPoint: UnitPoint = .bottom) {
        self.init(gradient: Gradient(colors: colors), startPoint: startPoint, endPoint: endPoint)
    }

    public init(stops: [Gradient.Stop], startPoint: UnitPoint = .top, endPoint: UnitPoint = .bottom) {
        self.init(gradient: Gradient(stops: stops), startPoint: startPoint, endPoint: endPoint)
    }

    public var css: String {
        "linear-gradient(\(direction), \(gradient.css()))"
    }

    private var direction: String {
        let isOpposite = startPoint.x == 1 - endPoint.x && startPoint.y == 1 - endPoint.y
        if isOpposite, let side = endPoint.side {
            return "to " + side
        }
        // CSS angles start at the top and turn clockwise.
        let angle = arcTangent2(endPoint.x - startPoint.x, -(endPoint.y - startPoint.y))
        return Angle.radians(angle).css
    }
}

/// Colors that blend outward from a center.
public struct RadialGradient: UIGradient, Hashable {
    public var gradient: Gradient
    public var center: UnitPoint
    /// The distance, in pixels, where the first color is.
    public var startRadius: Double
    /// The distance, in pixels, where the last color is.
    public var endRadius: Double

    public init(gradient: Gradient, center: UnitPoint = .center, startRadius: Double = 0, endRadius: Double) {
        self.gradient = gradient
        self.center = center
        self.startRadius = startRadius
        self.endRadius = endRadius
    }

    public init(colors: [Color], center: UnitPoint = .center, startRadius: Double = 0, endRadius: Double) {
        self.init(gradient: Gradient(colors: colors), center: center, startRadius: startRadius, endRadius: endRadius)
    }

    public var css: String {
        let stops = gradient.css { location in
            format(((startRadius + location * (endRadius - startRadius)) * 10).rounded() / 10) + "px"
        }
        return "radial-gradient(circle \(format(endRadius))px at \(center.css), \(stops))"
    }
}

/// Colors that blend around a center, like the hands of a clock.
public struct AngularGradient: UIGradient, Hashable {
    public var gradient: Gradient
    public var center: UnitPoint
    /// Where the first color is: zero is the trailing side, turning clockwise.
    public var startAngle: Angle

    public init(gradient: Gradient, center: UnitPoint = .center, startAngle: Angle = .zero) {
        self.gradient = gradient
        self.center = center
        self.startAngle = startAngle
    }

    public init(colors: [Color], center: UnitPoint = .center, startAngle: Angle = .zero) {
        self.init(gradient: Gradient(colors: colors), center: center, startAngle: startAngle)
    }

    public var css: String {
        // CSS starts at the top; SwiftUI at the trailing side.
        "conic-gradient(from \(Angle.degrees(startAngle.degrees + 90).css) at \(center.css), \(gradient.css()))"
    }
}

/// The angle of the vector (x, y) from the y axis, in radians, without Foundation.
func arcTangent2(_ x: Double, _ y: Double) -> Double {
    if x == 0 && y == 0 { return 0 }
    func arcTangent(_ value: Double) -> Double {
        if value < 0 { return -arcTangent(-value) }
        if value > 1 { return Double.pi / 2 - arcTangent(1 / value) }
        // Halve the angle twice, then sum the series.
        var reduced = value
        for _ in 0..<2 { reduced /= 1 + (1 + reduced * reduced).squareRoot() }
        let square = reduced * reduced
        var term = reduced
        var sum = 0.0
        for n in stride(from: 1.0, through: 15.0, by: 2.0) {
            sum += term / n
            term *= -square
        }
        return sum * 4
    }
    // Angle from the positive y axis, clockwise toward positive x.
    if y > 0 { return arcTangent(x / y) }
    if y < 0 { return Double.pi + arcTangent(x / y) }
    return x > 0 ? Double.pi / 2 : -Double.pi / 2
}

/// A frosted, see-through background that blurs what is behind it.
public struct Material: Sendable, Hashable {
    let opacity: Double
    let blur: Double

    public static let ultraThinMaterial = Material(opacity: 0.35, blur: 8)
    public static let thinMaterial = Material(opacity: 0.5, blur: 12)
    public static let regularMaterial = Material(opacity: 0.65, blur: 20)
    public static let thickMaterial = Material(opacity: 0.8, blur: 24)
    public static let ultraThickMaterial = Material(opacity: 0.9, blur: 30)
}
