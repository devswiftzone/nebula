/// A shape: its corners, for ``AttributedHTML/clipShape(_:)`` and the shape views.
public protocol UIShape: Sendable {
    /// The shape's `border-radius`.
    var cornerCSS: String { get }
}

/// The style every shape view starts with: it fills its container, like a
/// ``Color``, in the current text color. Give it a `frame` to size it.
private func shapeStyle(_ corners: String) -> HTMLAttributes {
    let style = UIStyle()
        .setting("background", "currentColor")
        .setting("border-radius", corners)
        .setting("align-self", "stretch")
        .setting("justify-self", "stretch")
        .setting("box-sizing", "border-box")
    return HTMLAttributes([HTMLAttribute("style", style.css)])
}

/// A rectangle.
public struct Rectangle: UIContainer, UIShape {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: EmptyHTML { EmptyHTML() }
    public var cornerCSS: String { "0" }

    public init() {
        attributes = shapeStyle("0")
    }
}

/// A rectangle with rounded corners.
public struct RoundedRectangle: UIContainer, UIShape {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: EmptyHTML { EmptyHTML() }
    public let cornerRadius: Length
    public var cornerCSS: String { cornerRadius.css }

    public init(cornerRadius: Length) {
        self.cornerRadius = cornerRadius
        attributes = shapeStyle(cornerRadius.css)
    }
}

/// A circle, as wide as it is tall.
public struct Circle: UIContainer, UIShape {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: EmptyHTML { EmptyHTML() }
    public var cornerCSS: String { "50%" }

    public init() {
        attributes = shapeStyle("50%")
        attributes.set(HTMLAttribute("style", "aspect-ratio: 1"))
    }
}

/// An ellipse that fills its frame.
public struct Ellipse: UIContainer, UIShape {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: EmptyHTML { EmptyHTML() }
    public var cornerCSS: String { "50%" }

    public init() {
        attributes = shapeStyle("50%")
    }
}

/// A rectangle with fully rounded ends, like a pill.
public struct Capsule: UIContainer, UIShape {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: EmptyHTML { EmptyHTML() }
    public var cornerCSS: String { "9999px" }

    public init() {
        attributes = shapeStyle("9999px")
    }
}

extension UIShape where Self: AttributedHTML {
    /// Fills the shape with a color.
    public func fill(_ color: Color) -> Self {
        uiStyle(UIStyle().setting("background", color.css))
    }

    /// Fills the shape with a gradient.
    public func fill(_ gradient: some UIGradient) -> Self {
        uiStyle(UIStyle().setting("background", gradient.css))
    }

    /// Draws the shape's outline, inside its frame, and leaves it empty.
    public func stroke(_ color: Color, lineWidth: Length = 1) -> Self {
        uiStyle(UIStyle().setting("background", "none").border(color, width: lineWidth))
    }
}
