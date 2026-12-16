/// Text, escaped so it cannot add markup.
///
/// A string in an ``HTMLBuilder`` becomes `Text`, so you rarely write it.
public struct Text: PrimitiveHTML, Sendable {
    /// The text, before escaping.
    public var content: String

    /// Creates text that is escaped when rendered.
    public init(_ content: String) {
        self.content = content
    }

    public static func _render(_ html: Text, into renderer: inout HTMLRenderer) {
        renderer.write(escaped: html.content)
    }
}

/// Markup written exactly as given, without escaping.
///
/// Use it only for markup you trust, such as an inline script you wrote.
/// Never pass it text that comes from a user.
public struct RawHTML: PrimitiveHTML, Sendable {
    /// The markup, written as is.
    public var content: String

    /// Creates markup that is written without escaping.
    public init(_ content: String) {
        self.content = content
    }

    public static func _render(_ html: RawHTML, into renderer: inout HTMLRenderer) {
        renderer.write(raw: html.content)
    }
}

/// Groups HTML without adding an element around it.
public struct Group<Child: HTML>: HTML {
    /// The grouped HTML.
    public var content: Child

    /// Groups the HTML the builder gives.
    public init(@HTMLBuilder content: () -> Child) {
        self.content = content()
    }

    public var body: Child { content }
}

/// HTML for each element of a sequence.
///
/// ```swift
/// Ul {
///     ForEach(users) { user in
///         Li { user.name }
///     }
/// }
/// ```
public struct ForEach<Data: Sequence, Child: HTML>: PrimitiveHTML {
    /// The sequence to render.
    public var data: Data
    /// Makes the HTML for one element of ``data``.
    public var content: (Data.Element) -> Child

    /// Renders `content` for each element of `data`, in order.
    public init(_ data: Data, @HTMLBuilder content: @escaping (Data.Element) -> Child) {
        self.data = data
        self.content = content
    }

    public static func _render(_ html: ForEach, into renderer: inout HTMLRenderer) {
        for element in html.data {
            Child._render(html.content(element), into: &renderer)
        }
    }
}
