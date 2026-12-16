/// Builds HTML from a list of children, with `if`, `switch`, `for` and plain strings.
///
/// ```swift
/// Ul {
///     if items.isEmpty {
///         Li { "Nothing yet" }
///     }
///     for item in items {
///         Li { item.name }
///     }
/// }
/// ```
///
/// A string in a builder becomes ``Text``, so it is escaped.
@resultBuilder
public enum HTMLBuilder {
    public static func buildExpression<Content: HTML>(_ content: Content) -> Content {
        content
    }

    public static func buildExpression(_ text: String) -> Text {
        Text(text)
    }

    public static func buildBlock() -> EmptyHTML {
        EmptyHTML()
    }

    public static func buildBlock<Content: HTML>(_ content: Content) -> Content {
        content
    }

    public static func buildBlock<each Content: HTML>(
        _ content: repeat each Content
    ) -> TupleHTML<repeat each Content> {
        TupleHTML(repeat each content)
    }

    public static func buildOptional<Content: HTML>(_ content: Content?) -> Content? {
        content
    }

    public static func buildEither<First: HTML, Second: HTML>(
        first content: First
    ) -> ConditionalHTML<First, Second> {
        .first(content)
    }

    public static func buildEither<First: HTML, Second: HTML>(
        second content: Second
    ) -> ConditionalHTML<First, Second> {
        .second(content)
    }

    public static func buildArray<Content: HTML>(_ content: [Content]) -> [Content] {
        content
    }

    public static func buildLimitedAvailability<Content: HTML>(_ content: Content) -> AnyHTML {
        AnyHTML(content)
    }
}

/// HTML with nothing in it.
public struct EmptyHTML: PrimitiveHTML, Sendable {
    public init() {}

    public static func _render(_ html: EmptyHTML, into renderer: inout HTMLRenderer) {}
}

/// Several pieces of HTML, one after the other. ``HTMLBuilder`` makes these.
public struct TupleHTML<each Child: HTML>: PrimitiveHTML {
    public let children: (repeat each Child)

    public init(_ children: repeat each Child) {
        self.children = (repeat each children)
    }

    public static func _render(_ html: TupleHTML, into renderer: inout HTMLRenderer) {
        for child in repeat each html.children {
            renderHTML(child, into: &renderer)
        }
    }
}

/// One of two pieces of HTML, from an `if`/`else` or `switch` in a builder.
public enum ConditionalHTML<First: HTML, Second: HTML>: PrimitiveHTML {
    case first(First)
    case second(Second)

    public static func _render(_ html: ConditionalHTML, into renderer: inout HTMLRenderer) {
        switch html {
        case .first(let content): First._render(content, into: &renderer)
        case .second(let content): Second._render(content, into: &renderer)
        }
    }
}

extension Optional: HTML where Wrapped: HTML {}

extension Optional: PrimitiveHTML where Wrapped: HTML {
    public static func _render(_ html: Wrapped?, into renderer: inout HTMLRenderer) {
        if let html {
            Wrapped._render(html, into: &renderer)
        }
    }
}

extension Array: HTML where Element: HTML {}

extension Array: PrimitiveHTML where Element: HTML {
    public static func _render(_ html: [Element], into renderer: inout HTMLRenderer) {
        for element in html {
            Element._render(element, into: &renderer)
        }
    }
}

/// Any HTML, with its type erased.
public struct AnyHTML: PrimitiveHTML {
    private let renderContent: (inout HTMLRenderer) -> Void

    public init<Content: HTML>(_ content: Content) {
        renderContent = { Content._render(content, into: &$0) }
    }

    public static func _render(_ html: AnyHTML, into renderer: inout HTMLRenderer) {
        html.renderContent(&renderer)
    }
}

/// Renders `html` with its own type's implementation.
@inline(__always)
func renderHTML<Content: HTML>(_ html: Content, into renderer: inout HTMLRenderer) {
    Content._render(html, into: &renderer)
}
