// Styles that apply under a condition: a state such as hover or focus, a screen
// size, or the color scheme. Inline styles cannot say "when", so each condition
// becomes a CSS rule for a generated class. The rule travels with its element: the
// renderer collects it into the page's `<style>`, or into one before a fragment.

/// When a conditional style applies, for `style(when:_:)`.
///
/// ```swift
/// Button("Save")
///     .style(when: .focusVisible) { $0.border(.blue, width: 2) }
///     .style(when: .compact) { $0.frame(maxWidth: .infinity) }
/// ```
///
/// Combine conditions with ``and(_:)``: `.dark.and(.hover)`. A condition on client
/// state, `.state("open")`, needs Alpine.js.
public struct StyleCondition: Sendable, Hashable {
    /// What follows the class in the selector, such as `:hover`.
    var selector: String
    /// The media queries the rule sits in, joined with `and`.
    var media: [String]
    /// A JavaScript expression on client state; while it is true, Alpine.js gives
    /// the view the rule's class.
    var client: String?

    init(selector: String = "", media: [String] = [], client: String? = nil) {
        self.selector = selector
        self.media = media
        self.client = client
    }

    /// A condition of your own: a selector suffix, such as `:first-child`, and a
    /// media query, such as `(orientation: portrait)`.
    public static func custom(selector: String = "", media: String? = nil) -> StyleCondition {
        StyleCondition(selector: selector, media: media.map { [$0] } ?? [])
    }

    /// Both conditions.
    public func and(_ other: StyleCondition) -> StyleCondition {
        let both = [client, other.client].compactMap { $0 }.map { "(\($0))" }
        return StyleCondition(
            selector: selector + other.selector,
            media: media + other.media,
            client: both.isEmpty ? nil : both.joined(separator: " && ")
        )
    }

    // MARK: States

    /// The pointer is over the view. Devices without hover, such as phones, skip it,
    /// so a tap does not leave the style stuck.
    public static let hover = StyleCondition(selector: ":hover", media: ["(hover: hover)"])
    /// The view has keyboard or pointer focus.
    public static let focus = StyleCondition(selector: ":focus")
    /// The view has focus the browser shows, usually from the keyboard.
    public static let focusVisible = StyleCondition(selector: ":focus-visible")
    /// The view, or something in it, has focus.
    public static let focusWithin = StyleCondition(selector: ":focus-within")
    /// The view is being pressed.
    public static let pressed = StyleCondition(selector: ":active")
    /// The control is disabled, with the `disabled` attribute or `aria-disabled="true"`.
    public static let disabled = StyleCondition(selector: #":is(:disabled, [aria-disabled="true"])"#)
    /// The control is not disabled. Combine it with another state: `.hover.and(.enabled)`.
    public static let enabled = StyleCondition(selector: #":not(:disabled, [aria-disabled="true"])"#)

    // MARK: Sizes

    /// A narrow window, such as a phone's: less than 640 points wide.
    public static let compact = maxWidth(639)
    /// A window at least 640 points wide.
    public static let regular = minWidth(640)

    /// A window at least `width` wide.
    public static func minWidth(_ width: Length) -> StyleCondition {
        StyleCondition(media: ["(min-width: \(width.css))"])
    }

    /// A window at most `width` wide.
    public static func maxWidth(_ width: Length) -> StyleCondition {
        StyleCondition(media: ["(max-width: \(width.css))"])
    }

    // MARK: Preferences

    /// The system uses a dark appearance.
    public static let dark = StyleCondition(media: ["(prefers-color-scheme: dark)"])
    /// The system uses a light appearance.
    public static let light = StyleCondition(media: ["(prefers-color-scheme: light)"])
    /// The user asked for less motion.
    public static let reducedMotion = StyleCondition(media: ["(prefers-reduced-motion: reduce)"])

    /// The class and the CSS rule for `style` under this condition.
    func rule(for style: UIStyle) -> (className: String, rule: String) {
        let declarations = style.declarations.map { "\($0.property):\($0.value) !important" }.joined(separator: ";")
        let query = media.isEmpty ? "" : "@media " + media.joined(separator: " and ")
        let className = HTMLAttribute.generatedClassName(
            for: query + "|" + selector + "|" + (client ?? "") + "|" + declarations
        )
        let block = ".\(className)\(selector){\(declarations)}"
        return (className, query.isEmpty ? block : "\(query){\(block)}")
    }
}

extension AttributedHTML {
    /// Changes the view's style when `condition` holds, such as on hover, on a
    /// narrow screen or in dark mode.
    ///
    /// ```swift
    /// Div { card }
    ///     .padding(24)
    ///     .style(when: .compact) { $0.padding(12) }
    /// ```
    ///
    /// The view gets a generated class, and its rule goes into the page's CSS. The
    /// rule's declarations are `!important`, so they win over the view's inline style.
    public func style(when condition: StyleCondition, _ style: (UIStyle) -> UIStyle) -> Self {
        let style = style(UIStyle())
        guard !style.isEmpty else { return self }
        let (className, rule) = condition.rule(for: style)
        var copy =
            if let client = condition.client {
                merging(entry: "'\(className)': \(client)", intoObject: "x-bind:class")
            } else {
                attribute("class", className)
            }
        copy.attributes.set(.styleRule(className, rule))
        return copy
    }

    /// Changes the view's style while the pointer is over it, in the browser.
    ///
    /// ```swift
    /// Button("Save")
    ///     .background(.indigo)
    ///     .hoverStyle { $0.background(.blue).scaleEffect(1.05) }
    /// ```
    ///
    /// It is a CSS rule, as with `style(when: .hover)`; `animated` eases the change in and out.
    public func hoverStyle(animated: Bool = true, _ style: (UIStyle) -> UIStyle) -> Self {
        let hover = style(UIStyle())
        guard !hover.isEmpty else { return self }
        let element = self.style(when: .hover) { _ in hover }
        return animated ? element.uiStyle(UIStyle().setting("transition", "all 0.15s ease")) : element
    }

    /// Changes the view's style while it has visible focus, as `style(when: .focusVisible)` does.
    public func focusStyle(_ style: (UIStyle) -> UIStyle) -> Self {
        self.style(when: .focusVisible, style)
    }

    /// Changes the view's style while it is pressed, as `style(when: .pressed)` does.
    public func pressedStyle(_ style: (UIStyle) -> UIStyle) -> Self {
        self.style(when: .pressed, style)
    }

    /// Changes the control's style while it is disabled, as `style(when: .disabled)` does.
    public func disabledStyle(_ style: (UIStyle) -> UIStyle) -> Self {
        self.style(when: .disabled, style)
    }

    /// Hides the view, taking no space, when `condition` holds, such as `.compact`.
    public func hidden(when condition: StyleCondition) -> Self {
        style(when: condition) { $0.setting("display", "none") }
    }

    /// Sets the color scheme of the view and what it holds, which ``Color/init(light:dark:)``
    /// and the semantic colors follow, as do form controls and scroll bars. `nil`
    /// follows the system's.
    ///
    /// Put it on the ``Document`` to make the whole page follow the system.
    public func preferredColorScheme(_ scheme: ColorScheme?) -> Self {
        uiStyle(UIStyle().setting("color-scheme", scheme?.rawValue ?? "light dark"))
    }
}

extension HTML {
    /// Changes the view's style when `condition` holds.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func style(when condition: StyleCondition, _ style: (UIStyle) -> UIStyle) -> Div<Self> {
        Div { self }.style(when: condition, style)
    }

    /// Hides the view, taking no space, when `condition` holds.
    ///
    /// The HTML is wrapped in a `<div>` that takes the style.
    public func hidden(when condition: StyleCondition) -> Div<Self> {
        Div { self }.hidden(when: condition)
    }
}

extension HStack {
    /// Lays the children out top to bottom, each as wide as the stack, when
    /// `condition` holds: a row on wide screens, a column on phones.
    ///
    /// ```swift
    /// HStack(spacing: 24) { sidebar; content }
    ///     .stacksVertically(when: .compact)
    /// ```
    public func stacksVertically(when condition: StyleCondition = .compact) -> Self {
        style(when: condition) { $0.setting("flex-direction", "column").setting("align-items", "stretch") }
    }
}

/// A light or dark appearance.
public enum ColorScheme: String, Sendable, Hashable {
    case light
    case dark
}

extension Color {
    /// A color for each appearance: `light` in light mode and `dark` in dark mode.
    ///
    /// It follows the `color-scheme` of the view, which is light unless
    /// `preferredColorScheme(_:)` says otherwise: put `.preferredColorScheme(nil)` on
    /// the page to follow the system.
    public init(light: Color, dark: Color) {
        self.init("light-dark(\(light.css), \(dark.css))")
    }

    /// The background of a page.
    public static let background = Color(light: Color("#ffffff"), dark: Color("#000000"))
    /// The background of grouped content, such as a card, on ``background``.
    public static let secondaryBackground = Color(light: Color("#f2f2f7"), dark: Color("#1c1c1e"))
    /// The background of content grouped inside ``secondaryBackground``.
    public static let tertiaryBackground = Color(light: Color("#ffffff"), dark: Color("#2c2c2e"))
    /// The color of text.
    public static let label = Color(light: Color("#000000"), dark: Color("#ffffff"))
    /// The color of less important text.
    public static let secondaryLabel = Color(
        light: Color("rgb(60 60 67 / 0.6)"),
        dark: Color("rgb(235 235 245 / 0.6)")
    )
    /// The color of lines between content.
    public static let separator = Color(
        light: Color("rgb(60 60 67 / 0.29)"),
        dark: Color("rgb(84 84 88 / 0.6)")
    )
}
