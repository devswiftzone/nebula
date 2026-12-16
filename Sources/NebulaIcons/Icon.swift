@_exported import NebulaUI

/// The `<svg>` element, for ``Icon``.
public enum SVGTag: HTMLTagDefinition {
    public static var name: String { "svg" }
}

/// An icon from Lucide (https://lucide.dev), drawn inline as SVG.
///
/// ```swift
/// Icon(.settings)
/// Icon(.heart).size(24).foregroundStyle(.pink)
/// Button { Icon(.trash2, label: "Delete") }
/// IconLabel("Settings", icon: .settings)
/// ```
///
/// An icon is as tall as the text around it, and drawn in its color. Icons are
/// decoration that screen readers skip, unless you give one a `label`, which an
/// icon that stands alone, such as in an icon button, needs.
///
/// NebulaIcons holds no icons itself. `swift package nebula-icons` finds the icons
/// your code uses, downloads them from Lucide, and writes them to
/// `NebulaIcons.generated.swift` in your target, which you commit. Builds then
/// need no network, and the binary holds only your icons. Run it again when you
/// use another icon: until then the compiler says the name does not exist.
///
/// ```sh
/// swift package --allow-network-connections all:443 --allow-writing-to-package-directory nebula-icons
/// ```
public struct Icon: PrimitiveHTML, AttributedHTML, Sendable {
    public typealias Tag = SVGTag

    /// An icon's name and drawing.
    public struct Name: Sendable, Hashable {
        /// Lucide's name for the icon, such as `arrow-right`.
        public let id: String
        let markup: String

        /// An icon drawn by `svg`: the shapes inside a 24 by 24 `<svg>` element, drawn
        /// with lines in the current color. `swift package nebula-icons` writes these
        /// for Lucide's icons; write one yourself for an icon of your own.
        ///
        /// The markup goes into the page as it is, so it must come from you, never
        /// from a user.
        public init(_ id: String, svg: String) {
            self.id = id
            self.markup = svg
        }
    }

    /// The icon drawn.
    public let name: Name
    public var attributes: HTMLAttributes

    /// The icon `name`. With a `label`, screen readers read it; without one they skip the icon.
    public init(_ name: Name, label: String? = nil) {
        self.name = name
        var attributes = HTMLAttributes([
            HTMLAttribute("xmlns", "http://www.w3.org/2000/svg"),
            HTMLAttribute("width", "1em"),
            HTMLAttribute("height", "1em"),
            HTMLAttribute("viewBox", "0 0 24 24"),
            HTMLAttribute("fill", "none"),
            HTMLAttribute("stroke", "currentColor"),
            HTMLAttribute("stroke-width", "2"),
            HTMLAttribute("stroke-linecap", "round"),
            HTMLAttribute("stroke-linejoin", "round"),
        ])
        if let label {
            attributes.set(HTMLAttribute("role", "img"))
            attributes.set(HTMLAttribute("aria-label", label))
        } else {
            attributes.set(HTMLAttribute("aria-hidden", "true"))
        }
        attributes.set(HTMLAttribute("focusable", "false"))
        self.attributes = attributes
    }

    /// Sets the width and height.
    public func size(_ size: Length) -> Self {
        attribute("width", size.css).attribute("height", size.css)
    }

    /// Sets how thick the lines are, 2 by default.
    public func strokeWidth(_ width: Double) -> Self {
        let text = String(width)
        return attribute("stroke-width", text.hasSuffix(".0") ? String(text.dropLast(2)) : text)
    }

    public static func _render(_ html: Icon, into renderer: inout HTMLRenderer) {
        HTMLElement<SVGTag, RawHTML>._render(
            HTMLElement(attributes: html.attributes, content: RawHTML(html.name.markup)),
            into: &renderer
        )
    }
}

extension IconLabel where IconContent == Icon {
    /// A label of `title` and the icon `icon`.
    public init(_ title: String, icon: Icon.Name) {
        self.init(title) { Icon(icon) }
    }
}
