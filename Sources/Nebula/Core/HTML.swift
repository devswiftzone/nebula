/// A piece of HTML: an element, some text, or a component made of other HTML.
///
/// Write components the way you write SwiftUI views, by describing their
/// ``body`` with the ``HTMLBuilder`` result builder:
///
/// ```swift
/// struct Greeting: HTML {
///     var name: String
///
///     var body: some HTML {
///         P { "Hello, \(name)!" }
///             .class("greeting")
///     }
/// }
///
/// let html = Greeting(name: "Ada").render()
/// // <p class="greeting">Hello, Ada!</p>
/// ```
public protocol HTML {
    /// The type of HTML this component is made of.
    associatedtype Content: HTML

    /// The HTML this component is made of.
    @HTMLBuilder var body: Content { get }

    /// Writes `html` into `renderer`.
    ///
    /// Components get this for free from their ``body``. Only primitive types
    /// that write markup directly, such as ``HTMLElement``, implement it.
    static func _render(_ html: Self, into renderer: inout HTMLRenderer)
}

extension HTML {
    public static func _render(_ html: Self, into renderer: inout HTMLRenderer) {
        Content._render(html.body, into: &renderer)
    }

    /// Renders this HTML into a string.
    public func render() -> String {
        var renderer = HTMLRenderer()
        Self._render(self, into: &renderer)
        renderer.finishStyles(from: 0)
        return renderer.string
    }

    /// Renders this HTML as UTF-8 bytes, appending them to `bytes`.
    public func render(into bytes: inout [UInt8]) {
        let start = bytes.count
        var renderer = HTMLRenderer(bytes: bytes)
        bytes = []
        Self._render(self, into: &renderer)
        renderer.finishStyles(from: start)
        bytes = renderer.bytes
    }
}

/// HTML that writes its own markup instead of being made of other HTML.
///
/// Conform to this protocol, and implement `_render(_:into:)`, only to
/// write markup the DSL cannot express. Most code writes components instead.
public protocol PrimitiveHTML: HTML where Content == Never {}

extension PrimitiveHTML {
    public var body: Never {
        fatalError("\(Self.self) is a primitive and has no body")
    }
}

extension Never: HTML {
    public typealias Content = Never

    public var body: Never {
        fatalError("Never has no body")
    }

    public static func _render(_ html: Never, into renderer: inout HTMLRenderer) {}
}
