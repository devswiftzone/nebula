/// How an ``IconLabel`` shows its parts.
public enum LabelStyle: Sendable, Hashable {
    /// The icon, then the title.
    case titleAndIcon
    /// The title alone.
    case titleOnly
    /// The icon alone; screen readers still read the title.
    case iconOnly
}

/// A title with an icon before it, like SwiftUI's `Label`.
///
/// ```swift
/// IconLabel("Settings", image: "/icons/settings.svg")
/// IconLabel("Settings") { Icon(.settings) }   // with NebulaIcons
/// ```
///
/// The icon is as tall as the text, and hidden from screen readers, which read the
/// title. (Nebula's `Label` is the HTML `<label>`.)
public struct IconLabel<IconContent: HTML>: HTML {
    /// The text.
    public var title: String
    /// The icon.
    public var icon: IconContent
    private var style: LabelStyle = .titleAndIcon

    /// A label of `title` and the icon `icon` draws.
    public init(_ title: String, @HTMLBuilder icon: () -> IconContent) {
        self.title = title
        self.icon = icon()
    }

    /// Sets which parts show.
    public func labelStyle(_ style: LabelStyle) -> Self {
        var copy = self
        copy.style = style
        return copy
    }

    public var body: some HTML {
        Span {
            if style != .titleOnly {
                Span { icon }
                    .accessibilityHidden()
                    .uiStyle(UIStyle().setting("display", "inline-flex").setting("flex", "none"))
            }
            if style == .iconOnly {
                Span(title).uiStyle(visuallyHidden)
            } else {
                Span(title)
            }
        }
        .uiStyle(UIStyle().setting("display", "inline-flex").setting("align-items", "center").setting("gap", "0.4em"))
    }
}

extension IconLabel where IconContent == Image {
    /// A label of `title` and the image at `source`, which should be square.
    public init(_ title: String, image source: String) {
        self.init(title) {
            Image(source, alt: "").frame(width: .em(1), height: .em(1))
        }
    }
}

/// Hides content on screen but keeps it for screen readers.
let visuallyHidden = UIStyle()
    .setting("position", "absolute")
    .setting("width", "1px")
    .setting("height", "1px")
    .setting("margin", "-1px")
    .setting("padding", "0")
    .setting("overflow", "hidden")
    .setting("clip-path", "inset(50%)")
    .setting("white-space", "nowrap")
    .setting("border", "0")
