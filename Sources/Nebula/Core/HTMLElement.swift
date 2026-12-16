/// A kind of HTML element, such as `div`. The types in ``Tags`` conform to it.
public protocol HTMLTagDefinition {
    /// The element's tag name, such as `div`.
    static var name: String { get }
}

/// A kind of element with no content and no closing tag, such as `img` or `input`.
public protocol HTMLVoidTag: HTMLTagDefinition {}

/// A kind of element whose content is text, so it can be made with a string:
/// `P("Hello")`, `Button("Save")`. `script` and `style` are not, because their
/// content must not be escaped: give them ``RawHTML`` instead.
public protocol HTMLTextTag: HTMLTagDefinition {}

/// HTML with attributes that modifiers such as ``class(_:)`` and ``hxGet(_:)`` can set.
///
/// Every modifier returns a copy of the element with the attribute set, so you
/// can chain them in any order, as with SwiftUI.
public protocol AttributedHTML: HTML {
    /// The kind of element, which decides the element-specific modifiers.
    associatedtype Tag: HTMLTagDefinition

    /// The element's attributes.
    var attributes: HTMLAttributes { get set }
}

/// An HTML element with content, such as `<div>…</div>`.
///
/// You use it through its aliases: ``Div``, ``P``, ``Button`` and the rest.
public struct HTMLElement<Tag: HTMLTagDefinition, Child: HTML>: PrimitiveHTML, AttributedHTML {
    /// The element's attributes, in the order they are written.
    public var attributes: HTMLAttributes
    /// The element's content.
    public var content: Child

    /// Creates the element with the content the builder gives.
    public init(@HTMLBuilder content: () -> Child) {
        self.attributes = HTMLAttributes()
        self.content = content()
    }

    /// Creates the element with these attributes and content.
    public init(attributes: HTMLAttributes, content: Child) {
        self.attributes = attributes
        self.content = content
    }

    public static func _render(_ html: HTMLElement, into renderer: inout HTMLRenderer) {
        renderer.write(raw: "<")
        renderer.write(raw: Tag.name)
        for attribute in html.attributes {
            renderer.write(attribute)
        }
        renderer.write(raw: ">")
        Child._render(html.content, into: &renderer)
        renderer.write(raw: "</")
        renderer.write(raw: Tag.name)
        renderer.write(raw: ">")
    }
}

extension HTMLElement where Child == EmptyHTML {
    /// Creates the element with no content.
    public init() {
        self.init(attributes: HTMLAttributes(), content: EmptyHTML())
    }
}

extension HTMLElement where Child == Text, Tag: HTMLTextTag {
    /// Creates the element with this text, escaped.
    public init(_ text: String) {
        self.init(attributes: HTMLAttributes(), content: Text(text))
    }
}

/// An HTML element with no content and no closing tag, such as `<img>`.
///
/// You use it through its aliases: ``Img``, ``Input``, ``Meta`` and the rest.
public struct HTMLVoidElement<Tag: HTMLVoidTag>: PrimitiveHTML, AttributedHTML, Sendable {
    /// The element's attributes, in the order they are written.
    public var attributes: HTMLAttributes

    /// Creates the element.
    public init() {
        self.attributes = HTMLAttributes()
    }

    /// Creates the element with these attributes.
    public init(attributes: HTMLAttributes) {
        self.attributes = attributes
    }

    public static func _render(_ html: HTMLVoidElement, into renderer: inout HTMLRenderer) {
        renderer.write(raw: "<")
        renderer.write(raw: Tag.name)
        for attribute in html.attributes {
            renderer.write(attribute)
        }
        renderer.write(raw: ">")
    }
}
