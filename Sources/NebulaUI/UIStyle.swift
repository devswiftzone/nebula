/// A list of CSS declarations, built with the same modifiers as views.
///
/// Views apply their modifiers through a `UIStyle`. You use one directly to
/// describe a state, as in `hoverStyle`:
///
/// ```swift
/// Button("Save").hoverStyle { $0.background(.blue).scaleEffect(1.05) }
/// ```
public struct UIStyle: Sendable, Hashable {
    /// One CSS declaration.
    public struct Declaration: Sendable, Hashable {
        /// The property, such as `padding-top`.
        public let property: String
        /// The value, such as `16px`.
        public let value: String
    }

    /// The declarations, in order. Setting a property again replaces its value in place.
    public private(set) var declarations: [Declaration] = []

    /// An empty style.
    public init() {}

    /// The declarations as the value of a `style` attribute.
    public var css: String {
        declarations.map { "\($0.property): \($0.value)" }.joined(separator: "; ")
    }

    /// Whether there are no declarations.
    public var isEmpty: Bool { declarations.isEmpty }

    /// Sets any CSS property.
    public func setting(_ property: String, _ value: String) -> UIStyle {
        var copy = self
        if let index = copy.declarations.firstIndex(where: { $0.property == property }) {
            copy.declarations[index] = Declaration(property: property, value: value)
        } else {
            copy.declarations.append(Declaration(property: property, value: value))
        }
        return copy
    }

    /// Adds space inside every edge.
    public func padding(_ length: Length = 16) -> UIStyle {
        padding(.all, length)
    }

    /// Adds space inside some edges.
    public func padding(_ edges: Edge.Set, _ length: Length = 16) -> UIStyle {
        edgeLengths("padding", edges, length)
    }

    /// Fills the background with a color.
    public func background(_ color: Color) -> UIStyle {
        setting("background-color", color.css)
    }

    /// Colors the text.
    public func foregroundStyle(_ color: Color) -> UIStyle {
        setting("color", color.css)
    }

    /// Sets the size, and how the content sits inside it.
    ///
    /// `.frame(maxWidth: .infinity)` takes all the width the container offers.
    /// Passing `alignment` makes the box a flex container that places its content.
    public func frame(
        width: Length? = nil,
        height: Length? = nil,
        minWidth: Length? = nil,
        maxWidth: Length? = nil,
        minHeight: Length? = nil,
        maxHeight: Length? = nil,
        alignment: Alignment? = nil
    ) -> UIStyle {
        var style = self
        let sizes: [(String, Length?)] = [
            ("width", width), ("height", height),
            ("min-width", minWidth), ("max-width", maxWidth),
            ("min-height", minHeight), ("max-height", maxHeight),
        ]
        for case (let property, let length?) in sizes {
            style = style.setting(property, length.css)
        }
        if maxWidth == .infinity {
            style = style.setting("width", "100%")
        }
        if maxHeight == .infinity {
            style = style.setting("height", "100%")
        }
        if let alignment {
            style = style.setting("display", "flex")
                .setting("justify-content", alignment.horizontal.flex)
                .setting("align-items", alignment.vertical.flex)
        }
        return style
    }

    /// Rounds the corners.
    public func cornerRadius(_ radius: Length) -> UIStyle {
        setting("border-radius", radius.css)
    }

    /// Draws a solid border.
    public func border(_ color: Color, width: Length = 1) -> UIStyle {
        setting("border", "\(width.css) solid \(color.css)")
    }

    /// Makes the view partly transparent: 0 is invisible, 1 unchanged.
    public func opacity(_ opacity: Double) -> UIStyle {
        setting("opacity", format(min(max(opacity, 0), 1)))
    }

    /// Adds a shadow.
    public func shadow(color: Color = Color.black.opacity(0.33), radius: Length, x: Length = 0, y: Length = 0)
        -> UIStyle
    {
        setting("box-shadow", "\(x.css) \(y.css) \(radius.css) \(color.css)")
    }

    /// Sets the font.
    public func font(_ font: Font) -> UIStyle {
        var style = setting("font-size", format(font.size) + "px")
            .setting("font-weight", String(font.weight.rawValue))
        if let family = font.design.css {
            style = style.setting("font-family", family)
        }
        return style
    }

    /// Sets the font weight.
    public func fontWeight(_ weight: Font.Weight) -> UIStyle {
        setting("font-weight", String(weight.rawValue))
    }

    /// Makes the text bold.
    public func bold() -> UIStyle { fontWeight(.bold) }

    /// Makes the text italic.
    public func italic() -> UIStyle { setting("font-style", "italic") }

    /// Lines up the lines of text.
    public func multilineTextAlignment(_ alignment: TextAlignment) -> UIStyle {
        setting("text-align", alignment.rawValue)
    }

    /// Moves the view without changing the layout around it.
    public func offset(x: Length = 0, y: Length = 0) -> UIStyle {
        setting("translate", "\(x.css) \(y.css)")
    }

    /// Scales the view without changing the layout around it.
    public func scaleEffect(_ scale: Double) -> UIStyle {
        setting("scale", format(scale))
    }

    /// Sets the pointer shown over the view, such as `pointer` or `not-allowed`.
    public func cursor(_ cursor: String) -> UIStyle {
        setting("cursor", cursor)
    }

    private func edgeLengths(_ property: String, _ edges: Edge.Set, _ length: Length) -> UIStyle {
        if edges == .all {
            return setting(property, length.css)
        }
        var style = self
        if edges.isSuperset(of: .vertical) {
            style = style.setting("\(property)-block", length.css)
        } else {
            if edges.contains(.top) { style = style.setting("\(property)-top", length.css) }
            if edges.contains(.bottom) { style = style.setting("\(property)-bottom", length.css) }
        }
        if edges.isSuperset(of: .horizontal) {
            style = style.setting("\(property)-inline", length.css)
        } else {
            if edges.contains(.leading) { style = style.setting("\(property)-inline-start", length.css) }
            if edges.contains(.trailing) { style = style.setting("\(property)-inline-end", length.css) }
        }
        return style
    }
}

extension AttributedHTML {
    /// Adds the declarations of `style` to the element's `style` attribute.
    public func uiStyle(_ style: UIStyle) -> Self {
        style.isEmpty ? self : attribute("style", style.css)
    }
}
