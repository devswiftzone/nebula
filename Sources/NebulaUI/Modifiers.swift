// The view modifiers. On an element they add to its `style` attribute and return the
// same element, so they chain. On any other HTML, such as a component, they wrap it
// in a `<div>` first; the modifiers after that add to the same `<div>`.

extension AttributedHTML {
    /// Adds space inside every edge.
    public func padding(_ length: Length = 16) -> Self {
        uiStyle(UIStyle().padding(length))
    }

    /// Adds space inside some edges.
    public func padding(_ edges: Edge.Set, _ length: Length = 16) -> Self {
        uiStyle(UIStyle().padding(edges, length))
    }

    /// Fills the background with a color.
    public func background(_ color: Color) -> Self {
        uiStyle(UIStyle().background(color))
    }

    /// Colors the text.
    public func foregroundStyle(_ color: Color) -> Self {
        uiStyle(UIStyle().foregroundStyle(color))
    }

    /// Sets the size, and how the content sits inside it. `.frame(maxWidth: .infinity)`
    /// takes all the width the container offers.
    public func frame(
        width: Length? = nil,
        height: Length? = nil,
        minWidth: Length? = nil,
        maxWidth: Length? = nil,
        minHeight: Length? = nil,
        maxHeight: Length? = nil,
        alignment: Alignment? = nil
    ) -> Self {
        uiStyle(
            UIStyle().frame(
                width: width,
                height: height,
                minWidth: minWidth,
                maxWidth: maxWidth,
                minHeight: minHeight,
                maxHeight: maxHeight,
                alignment: alignment
            ))
    }

    /// Rounds the corners.
    public func cornerRadius(_ radius: Length) -> Self {
        uiStyle(UIStyle().cornerRadius(radius))
    }

    /// Draws a solid border.
    public func border(_ color: Color, width: Length = 1) -> Self {
        uiStyle(UIStyle().border(color, width: width))
    }

    /// Makes the view partly transparent: 0 is invisible, 1 unchanged.
    public func opacity(_ opacity: Double) -> Self {
        uiStyle(UIStyle().opacity(opacity))
    }

    /// Adds a shadow.
    public func shadow(color: Color = Color.black.opacity(0.33), radius: Length, x: Length = 0, y: Length = 0) -> Self {
        uiStyle(UIStyle().shadow(color: color, radius: radius, x: x, y: y))
    }

    /// Sets the font.
    public func font(_ font: Font) -> Self {
        uiStyle(UIStyle().font(font))
    }

    /// Sets the font weight.
    public func fontWeight(_ weight: Font.Weight) -> Self {
        uiStyle(UIStyle().fontWeight(weight))
    }

    /// Makes the text bold.
    public func bold() -> Self {
        uiStyle(UIStyle().bold())
    }

    /// Makes the text italic.
    public func italic() -> Self {
        uiStyle(UIStyle().italic())
    }

    /// Lines up the lines of text.
    public func multilineTextAlignment(_ alignment: TextAlignment) -> Self {
        uiStyle(UIStyle().multilineTextAlignment(alignment))
    }

    /// Moves the view without changing the layout around it.
    public func offset(x: Length = 0, y: Length = 0) -> Self {
        uiStyle(UIStyle().offset(x: x, y: y))
    }

    /// Scales the view without changing the layout around it.
    public func scaleEffect(_ scale: Double) -> Self {
        uiStyle(UIStyle().scaleEffect(scale))
    }

    /// Sets the pointer shown over the view, such as `pointer`.
    public func cursor(_ cursor: String) -> Self {
        uiStyle(UIStyle().cursor(cursor))
    }
}

extension HTML {
    /// Adds space inside every edge.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func padding(_ length: Length = 16) -> Div<Self> {
        Div { self }.padding(length)
    }

    /// Adds space inside some edges.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func padding(_ edges: Edge.Set, _ length: Length = 16) -> Div<Self> {
        Div { self }.padding(edges, length)
    }

    /// Fills the background with a color.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func background(_ color: Color) -> Div<Self> {
        Div { self }.background(color)
    }

    /// Colors the text.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func foregroundStyle(_ color: Color) -> Div<Self> {
        Div { self }.foregroundStyle(color)
    }

    /// Sets the size, and how the content sits inside it. `.frame(maxWidth: .infinity)`
    /// takes all the width the container offers.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func frame(
        width: Length? = nil,
        height: Length? = nil,
        minWidth: Length? = nil,
        maxWidth: Length? = nil,
        minHeight: Length? = nil,
        maxHeight: Length? = nil,
        alignment: Alignment? = nil
    ) -> Div<Self> {
        Div { self }.frame(
            width: width,
            height: height,
            minWidth: minWidth,
            maxWidth: maxWidth,
            minHeight: minHeight,
            maxHeight: maxHeight,
            alignment: alignment
        )
    }

    /// Rounds the corners.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func cornerRadius(_ radius: Length) -> Div<Self> {
        Div { self }.cornerRadius(radius)
    }

    /// Draws a solid border.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func border(_ color: Color, width: Length = 1) -> Div<Self> {
        Div { self }.border(color, width: width)
    }

    /// Makes the view partly transparent: 0 is invisible, 1 unchanged.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func opacity(_ opacity: Double) -> Div<Self> {
        Div { self }.opacity(opacity)
    }

    /// Adds a shadow.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func shadow(color: Color = Color.black.opacity(0.33), radius: Length, x: Length = 0, y: Length = 0) -> Div<
        Self
    > {
        Div { self }.shadow(color: color, radius: radius, x: x, y: y)
    }

    /// Sets the font.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func font(_ font: Font) -> Div<Self> {
        Div { self }.font(font)
    }

    /// Sets the font weight.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func fontWeight(_ weight: Font.Weight) -> Div<Self> {
        Div { self }.fontWeight(weight)
    }

    /// Makes the text bold.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func bold() -> Div<Self> {
        Div { self }.bold()
    }

    /// Makes the text italic.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func italic() -> Div<Self> {
        Div { self }.italic()
    }

    /// Lines up the lines of text.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func multilineTextAlignment(_ alignment: TextAlignment) -> Div<Self> {
        Div { self }.multilineTextAlignment(alignment)
    }

    /// Moves the view without changing the layout around it.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func offset(x: Length = 0, y: Length = 0) -> Div<Self> {
        Div { self }.offset(x: x, y: y)
    }

    /// Scales the view without changing the layout around it.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func scaleEffect(_ scale: Double) -> Div<Self> {
        Div { self }.scaleEffect(scale)
    }

    /// Sets the pointer shown over the view, such as `pointer`.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func cursor(_ cursor: String) -> Div<Self> {
        Div { self }.cursor(cursor)
    }
}
