/// How text is cased, for `textCase(_:)`.
public enum TextCase: String, Sendable {
    case uppercase
    case lowercase
}

/// Whether the user can select text, for `textSelection(_:)`.
public enum TextSelectability: Sendable {
    case enabled
    case disabled
}

/// Space inside each edge, for `padding(_:)`.
public struct EdgeInsets: Sendable, Hashable {
    public var top: Length
    public var leading: Length
    public var bottom: Length
    public var trailing: Length

    public init(top: Length = 0, leading: Length = 0, bottom: Length = 0, trailing: Length = 0) {
        self.top = top
        self.leading = leading
        self.bottom = bottom
        self.trailing = trailing
    }
}

extension UIStyle {
    /// Shows at most `lines` lines, ending with "…" when the text is longer.
    public func lineLimit(_ lines: Int) -> UIStyle {
        setting("display", "-webkit-box")
            .setting("-webkit-box-orient", "vertical")
            .setting("-webkit-line-clamp", String(lines))
            .setting("line-clamp", String(lines))
            .setting("overflow", "hidden")
    }

    /// Underlines the text.
    public func underline(_ isActive: Bool = true, color: Color? = nil) -> UIStyle {
        decoration("underline", isActive, color)
    }

    /// Strikes through the text.
    public func strikethrough(_ isActive: Bool = true, color: Color? = nil) -> UIStyle {
        decoration("line-through", isActive, color)
    }

    /// Changes the space between letters.
    public func tracking(_ length: Length) -> UIStyle {
        setting("letter-spacing", length.css)
    }

    /// Changes the space between letters, as ``tracking(_:)`` does.
    public func kerning(_ length: Length) -> UIStyle {
        tracking(length)
    }

    /// Adds space between lines of text.
    public func lineSpacing(_ length: Length) -> UIStyle {
        setting("line-height", "calc(1.2em + \(length.css))")
    }

    /// Shows the text in capitals, or in small letters.
    public func textCase(_ textCase: TextCase?) -> UIStyle {
        setting("text-transform", textCase?.rawValue ?? "none")
    }

    /// Gives every digit the same width, so numbers that change do not move.
    public func monospacedDigit() -> UIStyle {
        setting("font-variant-numeric", "tabular-nums")
    }

    /// Sets the text in a face whose letters all have the same width.
    public func monospaced() -> UIStyle {
        setting("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace")
    }

    /// Lets the user select the text, or not.
    public func textSelection(_ selectability: TextSelectability) -> UIStyle {
        setting("user-select", selectability == .enabled ? "text" : "none")
    }

    /// Adds space inside each edge.
    public func padding(_ insets: EdgeInsets) -> UIStyle {
        setting("padding-top", insets.top.css)
            .setting("padding-inline-start", insets.leading.css)
            .setting("padding-bottom", insets.bottom.css)
            .setting("padding-inline-end", insets.trailing.css)
    }

    /// Keeps the view at its own size instead of shrinking it to fit.
    public func fixedSize() -> UIStyle {
        setting("flex-shrink", "0").setting("width", "max-content").setting("max-width", "none")
    }

    /// Hands out space in a stack: a view with a higher priority does not shrink
    /// before the others do.
    public func layoutPriority(_ priority: Double) -> UIStyle {
        setting("flex-shrink", priority > 0 ? "0" : "1")
    }

    /// Hides the view, keeping its space.
    public func hidden() -> UIStyle {
        setting("visibility", "hidden")
    }

    private func decoration(_ line: String, _ isActive: Bool, _ color: Color?) -> UIStyle {
        guard isActive else { return self }
        var style = appending(line, to: "text-decoration-line")
        if let color {
            style = style.setting("text-decoration-color", color.css)
        }
        return style
    }

    /// Adds `value` to a property that takes a list, such as `filter`.
    func appending(_ value: String, to property: String) -> UIStyle {
        let current = declarations.first { $0.property == property }?.value
        return setting(property, current.map { $0 + " " + value } ?? value)
    }
}

/// What a view is, for screen readers, for `accessibilityAddTraits(_:)`.
public struct AccessibilityTraits: OptionSet, Sendable, Hashable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// A heading; `accessibilityHeading(_:)` sets its level.
    public static let isHeader = AccessibilityTraits(rawValue: 1)
    /// A button, which also gets keyboard focus.
    public static let isButton = AccessibilityTraits(rawValue: 2)
    /// A link.
    public static let isLink = AccessibilityTraits(rawValue: 4)
    /// An image.
    public static let isImage = AccessibilityTraits(rawValue: 8)
    /// The chosen item, as in a list of tabs.
    public static let isSelected = AccessibilityTraits(rawValue: 16)
}

extension AttributedHTML {
    /// The text a screen reader reads for the view, instead of its content.
    public func accessibilityLabel(_ label: String) -> Self {
        attribute("aria-label", label)
    }

    /// More about what the view does, read after its label.
    public func accessibilityHint(_ hint: String) -> Self {
        attribute("aria-description", hint)
    }

    /// The view's value as text, such as "60 percent".
    public func accessibilityValue(_ value: String) -> Self {
        attribute("aria-valuetext", value)
    }

    /// Hides the view from screen readers, such as a decorative image.
    public func accessibilityHidden(_ isHidden: Bool = true) -> Self {
        isHidden ? attribute("aria-hidden", "true") : self
    }

    /// Tells screen readers what the view is.
    public func accessibilityAddTraits(_ traits: AccessibilityTraits) -> Self {
        var element = self
        if traits.contains(.isHeader) {
            element = element.attribute("role", "heading").attribute("aria-level", "2")
        }
        if traits.contains(.isButton) {
            element = element.attribute("role", "button").attribute("tabindex", "0")
        }
        if traits.contains(.isLink) {
            element = element.attribute("role", "link")
        }
        if traits.contains(.isImage) {
            element = element.attribute("role", "img")
        }
        if traits.contains(.isSelected) {
            element = element.attribute("aria-selected", "true")
        }
        return element
    }

    /// Makes the view a heading of `level`, from 1 to 6, for screen readers.
    public func accessibilityHeading(_ level: Int) -> Self {
        attribute("role", "heading").attribute("aria-level", String(Swift.min(Swift.max(level, 1), 6)))
    }
}
