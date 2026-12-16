// The text and layout modifiers, on elements and on any HTML. Generated from one
// table, like Modifiers.swift.

extension AttributedHTML {
    /// Shows at most `lines` lines, ending with "…" when the text is longer.
    public func lineLimit(_ lines: Int) -> Self {
        uiStyle(UIStyle().lineLimit(lines))
    }

    /// Underlines the text. Chained with `strikethrough`, both lines show.
    public func underline(_ isActive: Bool = true, color: Color? = nil) -> Self {
        decorating { $0.underline(isActive, color: color) }
    }

    /// Strikes through the text. Chained with `underline`, both lines show.
    public func strikethrough(_ isActive: Bool = true, color: Color? = nil) -> Self {
        decorating { $0.strikethrough(isActive, color: color) }
    }

    /// Changes the space between letters.
    public func tracking(_ length: Length) -> Self {
        uiStyle(UIStyle().tracking(length))
    }

    /// Changes the space between letters.
    public func kerning(_ length: Length) -> Self {
        uiStyle(UIStyle().kerning(length))
    }

    /// Adds space between lines of text.
    public func lineSpacing(_ length: Length) -> Self {
        uiStyle(UIStyle().lineSpacing(length))
    }

    /// Shows the text in capitals, or in small letters.
    public func textCase(_ textCase: TextCase?) -> Self {
        uiStyle(UIStyle().textCase(textCase))
    }

    /// Gives every digit the same width.
    public func monospacedDigit() -> Self {
        uiStyle(UIStyle().monospacedDigit())
    }

    /// Sets the text in a face whose letters all have the same width.
    public func monospaced() -> Self {
        uiStyle(UIStyle().monospaced())
    }

    /// Lets the user select the text, or not.
    public func textSelection(_ selectability: TextSelectability) -> Self {
        uiStyle(UIStyle().textSelection(selectability))
    }

    /// Adds space inside each edge.
    public func padding(_ insets: EdgeInsets) -> Self {
        uiStyle(UIStyle().padding(insets))
    }

    /// Keeps the view at its own size instead of shrinking it to fit.
    public func fixedSize() -> Self {
        uiStyle(UIStyle().fixedSize())
    }

    /// Hands out space in a stack: a view with a higher priority does not shrink first.
    public func layoutPriority(_ priority: Double) -> Self {
        uiStyle(UIStyle().layoutPriority(priority))
    }

    /// Hides the view, keeping its space.
    public func hidden() -> Self {
        uiStyle(UIStyle().hidden())
    }

    /// Adds a text decoration to the one the element has, so chained lines add up.
    private func decorating(_ add: (UIStyle) -> UIStyle) -> Self {
        let added = add(UIStyle())
        var copy = self
        for declaration in added.declarations {
            copy =
                declaration.property == "text-decoration-line"
                ? copy.appendingStyle(declaration.value, to: declaration.property)
                : copy.uiStyle(UIStyle().setting(declaration.property, declaration.value))
        }
        return copy
    }
}

extension HTML {
    /// Shows at most `lines` lines, ending with "…" when the text is longer.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func lineLimit(_ lines: Int) -> Div<Self> {
        Div { self }.lineLimit(lines)
    }

    /// Underlines the text. Chained with `strikethrough`, both lines show.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func underline(_ isActive: Bool = true, color: Color? = nil) -> Div<Self> {
        Div { self }.underline(isActive, color: color)
    }

    /// Strikes through the text. Chained with `underline`, both lines show.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func strikethrough(_ isActive: Bool = true, color: Color? = nil) -> Div<Self> {
        Div { self }.strikethrough(isActive, color: color)
    }

    /// Changes the space between letters.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func tracking(_ length: Length) -> Div<Self> {
        Div { self }.tracking(length)
    }

    /// Changes the space between letters.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func kerning(_ length: Length) -> Div<Self> {
        Div { self }.kerning(length)
    }

    /// Adds space between lines of text.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func lineSpacing(_ length: Length) -> Div<Self> {
        Div { self }.lineSpacing(length)
    }

    /// Shows the text in capitals, or in small letters.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func textCase(_ textCase: TextCase?) -> Div<Self> {
        Div { self }.textCase(textCase)
    }

    /// Gives every digit the same width.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func monospacedDigit() -> Div<Self> {
        Div { self }.monospacedDigit()
    }

    /// Sets the text in a face whose letters all have the same width.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func monospaced() -> Div<Self> {
        Div { self }.monospaced()
    }

    /// Lets the user select the text, or not.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func textSelection(_ selectability: TextSelectability) -> Div<Self> {
        Div { self }.textSelection(selectability)
    }

    /// Adds space inside each edge.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func padding(_ insets: EdgeInsets) -> Div<Self> {
        Div { self }.padding(insets)
    }

    /// Keeps the view at its own size instead of shrinking it to fit.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func fixedSize() -> Div<Self> {
        Div { self }.fixedSize()
    }

    /// Hands out space in a stack: a view with a higher priority does not shrink first.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func layoutPriority(_ priority: Double) -> Div<Self> {
        Div { self }.layoutPriority(priority)
    }

    /// Hides the view, keeping its space.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func hidden() -> Div<Self> {
        Div { self }.hidden()
    }
}
