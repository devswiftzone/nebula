extension Color {
    /// The tint set with `.tint(_:)` on the view or one around it, or blue.
    public static let accentColor = Color("var(--nebula-tint, #007aff)")

    /// The tint, mixed with transparency: `percent` from 0 to 100.
    static func accent(_ percent: Int) -> Color {
        Color("color-mix(in srgb, var(--nebula-tint, #007aff) \(percent)%, transparent)")
    }
}

/// How a button or link looks, for ``AttributedHTML/buttonStyle(_:)``.
///
/// ```swift
/// Button("Save").buttonStyle(.borderedProminent)
/// A("Cancel").href("/").buttonStyle(.bordered)
/// ```
///
/// The styles use the tint, which `.tint(_:)` sets.
public struct ButtonStyle: Sendable, Hashable {
    /// The style of the button.
    public var base: UIStyle
    /// The changes while the pointer is over it.
    public var hover: UIStyle
    /// The changes while it is pressed.
    public var pressed: UIStyle

    /// A style of your own. Every style also gets a focus ring in the tint, and
    /// half its opacity when disabled.
    public init(base: UIStyle, hover: UIStyle = UIStyle(), pressed: UIStyle = UIStyle().opacity(0.75)) {
        self.base = base
        self.hover = hover
        self.pressed = pressed
    }

    private static let reset = UIStyle()
        .setting("display", "inline-flex")
        .setting("align-items", "center")
        .setting("justify-content", "center")
        .setting("gap", "6px")
        .setting("border", "none")
        .setting("font", "inherit")
        .setting("text-decoration", "none")
        .setting("cursor", "pointer")

    private static let chrome =
        reset
        .padding(.vertical, 6)
        .padding(.horizontal, 14)
        .cornerRadius(8)
        .fontWeight(.medium)

    /// A tinted background, lighter than ``borderedProminent``.
    public static let bordered = ButtonStyle(
        base: chrome.background(.accent(15)).foregroundStyle(.accentColor),
        hover: UIStyle().background(.accent(25))
    )

    /// A filled background in the tint, for the main action.
    public static let borderedProminent = ButtonStyle(
        base: chrome.background(.accentColor).foregroundStyle(.white),
        hover: UIStyle().setting("filter", "brightness(1.1)")
    )

    /// Text in the tint, with no background.
    public static let borderless = ButtonStyle(
        base: reset.setting("background", "none").setting("padding", "0").foregroundStyle(.accentColor),
        hover: UIStyle().opacity(0.7)
    )

    /// No style at all: the text and font around it, and no background.
    public static let plain = ButtonStyle(
        base: reset.setting("background", "none").setting("padding", "0").setting("color", "inherit")
    )

    /// The default: ``bordered``.
    public static let automatic = bordered
}

extension AttributedHTML {
    /// Styles a button or link with a ``ButtonStyle``.
    public func buttonStyle(_ style: ButtonStyle) -> Self {
        var styled = uiStyle(style.base)
        if !style.hover.isEmpty {
            styled = styled.uiStyle(UIStyle().setting("transition", "all 0.15s ease"))
                .style(when: .hover.and(.enabled)) { _ in style.hover }
        }
        return styled.pressedState(style.pressed)
            .focusRing()
            .disabledStyle { $0.opacity(0.5).cursor("not-allowed") }
    }

    /// A ring in the tint while the control has visible focus.
    func focusRing() -> Self {
        style(when: .focusVisible) {
            $0.setting("outline", "2px solid var(--nebula-tint, #007aff)").setting("outline-offset", "2px")
        }
    }

    /// `style` while the control is pressed, unless it is disabled.
    func pressedState(_ style: UIStyle = UIStyle().opacity(0.75)) -> Self {
        style.isEmpty ? self : self.style(when: .pressed.and(.enabled)) { _ in style }
    }

    /// Shows `text` when the pointer rests on the view (`title`).
    public func help(_ text: String) -> Self {
        attribute("title", text)
    }

    /// Tints the controls and button styles inside the view.
    public func tint(_ color: Color) -> Self {
        uiStyle(UIStyle().setting("--nebula-tint", color.css))
    }
}

extension HTML {
    /// Tints the controls and button styles inside the view.
    ///
    /// The HTML is wrapped in a `<div>` with `display: contents`, which changes no layout.
    public func tint(_ color: Color) -> Div<Self> {
        Div { self }.uiStyle(UIStyle().setting("display", "contents").setting("--nebula-tint", color.css))
    }
}
