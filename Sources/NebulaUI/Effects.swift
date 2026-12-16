/// How content fills a frame of another shape.
public enum ContentMode: String, Sendable {
    /// The whole content shows, with space around it if needed.
    case fit = "contain"
    /// The content fills the frame, cut if needed.
    case fill = "cover"
}

extension UIStyle {
    /// Fills the background with a gradient.
    public func background(_ gradient: some UIGradient) -> UIStyle {
        setting("background-image", gradient.css)
    }

    /// Fills the background with a frosted material, which blurs what is behind it.
    public func background(_ material: Material) -> UIStyle {
        setting("background-color", "rgb(255 255 255 / \(format(material.opacity)))")
            .setting("backdrop-filter", "blur(\(format(material.blur))px) saturate(180%)")
            .setting("-webkit-backdrop-filter", "blur(\(format(material.blur))px) saturate(180%)")
    }

    /// Paints the text with a gradient.
    public func foregroundStyle(_ gradient: some UIGradient) -> UIStyle {
        setting("background-image", gradient.css)
            .setting("background-clip", "text")
            .setting("-webkit-background-clip", "text")
            .setting("color", "transparent")
    }

    /// Rotates the view around its center, without changing the layout around it.
    public func rotationEffect(_ angle: Angle) -> UIStyle {
        setting("rotate", angle.css)
    }

    /// Blurs the view.
    public func blur(radius: Length) -> UIStyle {
        addingFilter("blur(\(radius.css))")
    }

    /// Removes color: 0 leaves it, 1 makes it gray.
    public func grayscale(_ amount: Double) -> UIStyle {
        addingFilter("grayscale(\(format(amount)))")
    }

    /// Changes how strong the colors are: 0 is gray, 1 unchanged, more is stronger.
    public func saturation(_ amount: Double) -> UIStyle {
        addingFilter("saturate(\(format(amount)))")
    }

    /// Lightens the view by `amount`, or darkens it when negative.
    public func brightness(_ amount: Double) -> UIStyle {
        addingFilter("brightness(\(format(1 + amount)))")
    }

    /// Changes the contrast: 0 is flat gray, 1 unchanged, more is stronger.
    public func contrast(_ amount: Double) -> UIStyle {
        addingFilter("contrast(\(format(amount)))")
    }

    /// Puts the view in front of the views around it with a lower index.
    public func zIndex(_ index: Int) -> UIStyle {
        setting("z-index", String(index))
    }

    /// Cuts the view to a shape.
    public func clipShape(_ shape: some UIShape) -> UIStyle {
        setting("border-radius", shape.cornerCSS).setting("overflow", "hidden")
    }

    /// Cuts off what goes past the view's frame.
    public func clipped() -> UIStyle {
        setting("overflow", "hidden")
    }

    /// Keeps the view's width to height at `ratio`, and sets how an image or video
    /// fills it.
    public func aspectRatio(_ ratio: Double? = nil, contentMode: ContentMode = .fit) -> UIStyle {
        var style = setting("object-fit", contentMode.rawValue)
        if let ratio {
            style = style.setting("aspect-ratio", format((ratio * 10000).rounded() / 10000))
        }
        return style
    }

    private func addingFilter(_ function: String) -> UIStyle {
        appending(function, to: "filter")
    }
}

extension AttributedHTML {
    /// Fills the background with a gradient.
    public func background(_ gradient: some UIGradient) -> Self { uiStyle(UIStyle().background(gradient)) }
    /// Fills the background with a frosted material.
    public func background(_ material: Material) -> Self { uiStyle(UIStyle().background(material)) }
    /// Paints the text with a gradient.
    public func foregroundStyle(_ gradient: some UIGradient) -> Self { uiStyle(UIStyle().foregroundStyle(gradient)) }
    /// Rotates the view around its center.
    public func rotationEffect(_ angle: Angle) -> Self { uiStyle(UIStyle().rotationEffect(angle)) }
    /// Puts the view in front of the views around it with a lower index.
    public func zIndex(_ index: Int) -> Self { uiStyle(UIStyle().zIndex(index)) }
    /// Cuts the view to a shape.
    public func clipShape(_ shape: some UIShape) -> Self { uiStyle(UIStyle().clipShape(shape)) }
    /// Cuts off what goes past the view's frame.
    public func clipped() -> Self { uiStyle(UIStyle().clipped()) }

    /// Keeps the view's width to height at `ratio`, and sets how an image or video fills it.
    public func aspectRatio(_ ratio: Double? = nil, contentMode: ContentMode = .fit) -> Self {
        uiStyle(UIStyle().aspectRatio(ratio, contentMode: contentMode))
    }

    /// Blurs the view.
    ///
    /// The filters (`blur`, `grayscale`, `saturation`, `brightness`, `contrast`)
    /// add up when they are chained.
    public func blur(radius: Length) -> Self { addingFilter { $0.blur(radius: radius) } }
    /// Removes color: 0 leaves it, 1 makes it gray.
    public func grayscale(_ amount: Double) -> Self { addingFilter { $0.grayscale(amount) } }
    /// Changes how strong the colors are.
    public func saturation(_ amount: Double) -> Self { addingFilter { $0.saturation(amount) } }
    /// Lightens the view by `amount`, or darkens it when negative.
    public func brightness(_ amount: Double) -> Self { addingFilter { $0.brightness(amount) } }
    /// Changes the contrast.
    public func contrast(_ amount: Double) -> Self { addingFilter { $0.contrast(amount) } }

    /// Writes the filters as one declaration, so chained filters add up instead of
    /// replacing each other.
    private func addingFilter(_ add: (UIStyle) -> UIStyle) -> Self {
        appendingStyle(add(UIStyle()).declarations.first?.value ?? "", to: "filter")
    }

    /// Adds `value` to a property of the `style` attribute that takes a list, such
    /// as `filter`, or sets the property when the element does not have it.
    func appendingStyle(_ value: String, to property: String) -> Self {
        var copy = self
        let style = (attributes["style"] ?? nil) ?? ""
        var parts = style.split(separator: "; ").map(String.init)
        if let index = parts.lastIndex(where: { $0.hasPrefix(property + ": ") }) {
            parts[index] += " " + value
        } else {
            parts.append(property + ": " + value)
        }
        copy.attributes.remove("style")
        copy.attributes.set(HTMLAttribute("style", parts.joined(separator: "; ")))
        return copy
    }
}

extension HTML {
    /// Fills the background with a gradient. The HTML is wrapped in a `<div>`.
    public func background(_ gradient: some UIGradient) -> Div<Self> { Div { self }.background(gradient) }
    /// Fills the background with a frosted material. The HTML is wrapped in a `<div>`.
    public func background(_ material: Material) -> Div<Self> { Div { self }.background(material) }
    /// Paints the text with a gradient. The HTML is wrapped in a `<div>`.
    public func foregroundStyle(_ gradient: some UIGradient) -> Div<Self> { Div { self }.foregroundStyle(gradient) }
    /// Rotates the view around its center. The HTML is wrapped in a `<div>`.
    public func rotationEffect(_ angle: Angle) -> Div<Self> { Div { self }.rotationEffect(angle) }
    /// Cuts the view to a shape. The HTML is wrapped in a `<div>`.
    public func clipShape(_ shape: some UIShape) -> Div<Self> { Div { self }.clipShape(shape) }
    /// Blurs the view. The HTML is wrapped in a `<div>`.
    public func blur(radius: Length) -> Div<Self> { Div { self }.blur(radius: radius) }
    /// Removes color: 0 leaves it, 1 makes it gray. The HTML is wrapped in a `<div>`.
    public func grayscale(_ amount: Double) -> Div<Self> { Div { self }.grayscale(amount) }
    /// Changes how strong the colors are. The HTML is wrapped in a `<div>`.
    public func saturation(_ amount: Double) -> Div<Self> { Div { self }.saturation(amount) }
    /// Lightens or darkens the view. The HTML is wrapped in a `<div>`.
    public func brightness(_ amount: Double) -> Div<Self> { Div { self }.brightness(amount) }
    /// Changes the contrast. The HTML is wrapped in a `<div>`.
    public func contrast(_ amount: Double) -> Div<Self> { Div { self }.contrast(amount) }
    /// Puts the view in front of lower indexes. The HTML is wrapped in a `<div>`.
    public func zIndex(_ index: Int) -> Div<Self> { Div { self }.zIndex(index) }
    /// Cuts off what goes past the frame. The HTML is wrapped in a `<div>`.
    public func clipped() -> Div<Self> { Div { self }.clipped() }
    /// Keeps the view's width to height at `ratio`. The HTML is wrapped in a `<div>`.
    public func aspectRatio(_ ratio: Double? = nil, contentMode: ContentMode = .fit) -> Div<Self> {
        Div { self }.aspectRatio(ratio, contentMode: contentMode)
    }

    /// Layers `content` in front of the view, placed by `alignment` within the
    /// view's frame. The view keeps its size.
    ///
    /// ```swift
    /// Image("/avatar.png", alt: "Ada")
    ///     .frame(width: 64, height: 64)
    ///     .clipShape(Circle())
    ///     .overlay(alignment: .bottomTrailing) {
    ///         Circle().fill(.green).frame(width: 14, height: 14)
    ///     }
    /// ```
    ///
    /// The view and the layer go in a ``ZStack``, which needs ``UIStyles`` in the
    /// page's `<head>`. Clicks pass through the layer's empty space to the view.
    public func overlay<Overlay: HTML>(
        alignment: Alignment = .center,
        @HTMLBuilder content: () -> Overlay
    ) -> ZStack<TupleHTML<Self, Div<Overlay>>> {
        layered(
            ZStack {
                self
                layer(content(), alignment: alignment).class("nebula-overlay")
            }
        )
    }

    /// Layers `content` behind the view, filling the view's frame, with its content
    /// placed by `alignment`.
    ///
    /// ```swift
    /// Span("Sale").padding(8).background { Capsule().fill(.red) }
    /// ```
    public func background<Background: HTML>(
        alignment: Alignment = .center,
        @HTMLBuilder content: () -> Background
    ) -> ZStack<TupleHTML<Div<Background>, Self>> {
        layered(
            ZStack {
                layer(content(), alignment: alignment)
                self
            }
        )
    }
}

/// A stack whose children fill it, so the view keeps its own size and the layer
/// takes the view's size.
private func layered<Child: HTML>(_ stack: ZStack<Child>) -> ZStack<Child> {
    var stack = stack
    stack.attributes.remove("style")
    stack.attributes.set(HTMLAttribute("style", "display: grid; place-items: stretch"))
    return stack
}

/// A layer that fills the stack's cell and places its content by `alignment`. It
/// is a grid, so a shape or color in it fills it.
private func layer<Content: HTML>(_ content: Content, alignment: Alignment) -> Div<Content> {
    Div { content }.uiStyle(
        UIStyle()
            .setting("display", "grid")
            .setting("place-items", "\(alignment.vertical.grid) \(alignment.horizontal.grid)")
            .setting("align-self", "stretch")
            .setting("justify-self", "stretch")
    )
}
