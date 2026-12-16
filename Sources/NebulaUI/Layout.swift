/// A `<div>` with a style, which the stacks and spacers render as. Being an
/// element, modifiers on a stack add to its own style instead of wrapping it.
public protocol UIContainer: PrimitiveHTML, AttributedHTML where Tag == Tags.div {
    /// The type of the container's content.
    associatedtype Child: HTML
    /// The container's content.
    var content: Child { get }
}

extension UIContainer {
    public static func _render(_ html: Self, into renderer: inout HTMLRenderer) {
        HTMLElement<Tags.div, Child>._render(
            HTMLElement(attributes: html.attributes, content: html.content),
            into: &renderer
        )
    }
}

/// The space between children when a stack is given none.
let defaultSpacing: Length = 8

/// Lays out its children in a column.
///
/// ```swift
/// VStack(alignment: .leading, spacing: 4) {
///     H2("Ada Lovelace")
///     P("Mathematician")
/// }
/// ```
public struct VStack<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a column of `content`, with `spacing` between children.
    public init(
        alignment: HorizontalAlignment = .center,
        spacing: Length? = nil,
        @HTMLBuilder content: () -> Child
    ) {
        let style = UIStyle()
            .setting("display", "flex")
            .setting("flex-direction", "column")
            .setting("align-items", alignment.flex)
            .setting("gap", (spacing ?? defaultSpacing).css)
        attributes = HTMLAttributes([HTMLAttribute("style", style.css)])
        self.content = content()
    }
}

/// Lays out its children in a row.
///
/// ```swift
/// HStack(spacing: 12) {
///     Image("/avatar.png", alt: "").frame(width: 40, height: 40)
///     Text("Ada")
///     Spacer()
///     Button("Follow")
/// }
/// ```
public struct HStack<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a row of `content`, with `spacing` between children.
    public init(
        alignment: VerticalAlignment = .center,
        spacing: Length? = nil,
        @HTMLBuilder content: () -> Child
    ) {
        let style = UIStyle()
            .setting("display", "flex")
            .setting("flex-direction", "row")
            .setting("align-items", alignment.flex)
            .setting("gap", (spacing ?? defaultSpacing).css)
        attributes = HTMLAttributes([HTMLAttribute("style", style.css)])
        self.content = content()
    }
}

/// Lays its children on top of each other, the first at the back.
///
/// ```swift
/// ZStack(alignment: .bottomLeading) {
///     Color.indigo
///     Text("Caption").foregroundStyle(.white).padding(8)
/// }
/// .frame(height: 120)
/// ```
///
/// It needs ``UIStyles`` once in the page's `<head>`.
public struct ZStack<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a stack of `content`, placed by `alignment`.
    public init(alignment: Alignment = .center, @HTMLBuilder content: () -> Child) {
        let style = UIStyle()
            .setting("display", "grid")
            .setting("place-items", "\(alignment.vertical.grid) \(alignment.horizontal.grid)")
        attributes = HTMLAttributes([
            HTMLAttribute("class", "nebula-zstack"),
            HTMLAttribute("style", style.css),
        ])
        self.content = content()
    }
}

/// Space that grows to push the views around it apart, inside a stack.
public struct Spacer: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: EmptyHTML { EmptyHTML() }

    /// Creates a spacer that is never smaller than `minLength`.
    public init(minLength: Length? = nil) {
        var style = UIStyle().setting("flex", "1 1 0")
        if let minLength {
            style = style.setting("min-width", minLength.css).setting("min-height", minLength.css)
        }
        attributes = HTMLAttributes([HTMLAttribute("style", style.css)])
    }
}

/// A thin line that separates content, across the stack it is in.
public struct Divider: HTML {
    /// Creates a divider.
    public init() {}

    public var body: some HTML {
        HTMLVoidElement<Tags.hr>()
            .attribute(
                "style",
                "align-self: stretch; margin: 0; border: none; border-block-start: 1px solid rgb(0 0 0 / 0.12)"
            )
    }
}

/// An image.
///
/// ```swift
/// Image("/photos/beach.jpg", alt: "A beach at sunset")
///     .resizable()
///     .aspectRatio(contentMode: .fill)
///     .frame(height: 200)
/// ```
public struct Image: PrimitiveHTML, AttributedHTML {
    public typealias Tag = Tags.img
    public var attributes: HTMLAttributes

    /// How an image fills a frame of another shape.
    public enum ContentMode: String, Sendable {
        /// The whole image shows, with space around it if needed.
        case fit = "contain"
        /// The image fills the frame, cut if needed.
        case fill = "cover"
    }

    /// Creates an image from `source`. Describe it in `alt`; leave `alt` empty only
    /// when the image is decoration.
    public init(_ source: String, alt: String) {
        attributes = HTMLAttributes([
            HTMLAttribute("src", source),
            HTMLAttribute("alt", alt),
            HTMLAttribute("style", "display: block; max-width: 100%"),
        ])
    }

    /// Lets the image grow or shrink to its frame.
    public func resizable() -> Self {
        uiStyle(UIStyle().setting("width", "100%").setting("height", "100%"))
    }

    /// Keeps the image's shape inside its frame.
    public func aspectRatio(contentMode: ContentMode) -> Self {
        uiStyle(UIStyle().setting("object-fit", contentMode.rawValue))
    }

    public static func _render(_ html: Image, into renderer: inout HTMLRenderer) {
        HTMLVoidElement<Tags.img>._render(HTMLVoidElement(attributes: html.attributes), into: &renderer)
    }
}

/// The few CSS rules NebulaUI cannot write as inline styles. Put it once in the
/// page's `<head>`, next to ``NebulaScripts``.
public struct UIStyles: HTML, Sendable {
    /// The CSS.
    public static let css =
        ".nebula-zstack>*{grid-area:1/1}"
        + "@keyframes nebula-progress{from{translate:-100% 0}to{translate:250% 0}}"
        + ".nebula-progress-indeterminate{animation:nebula-progress 1.2s ease-in-out infinite}"
        + "@media (prefers-reduced-motion:reduce){.nebula-progress-indeterminate{animation:none;opacity:.5}}"

    /// Creates the `<style>` element.
    public init() {}

    public var body: some HTML {
        Style { RawHTML(Self.css) }
    }
}
