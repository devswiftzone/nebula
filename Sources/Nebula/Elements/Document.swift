/// A whole HTML page: the doctype, `<html>`, `<head>` and `<body>`.
///
/// It sets the charset, the viewport and the title for you. Modifiers on a
/// document apply to its `<body>`, so `.hxBoost()` boosts the whole page.
///
/// ```swift
/// Document(title: "Todos", lang: "es") {
///     HTMXScript()
///     AlpineScript()
/// } body: {
///     Main { TodoList(todos) }
/// }
/// .class("bg-white text-slate-900")
/// ```
public struct Document<HeadContent: HTML, BodyContent: HTML>: PrimitiveHTML, AttributedHTML {
    /// Modifiers on a document apply to its `<body>`.
    public typealias Tag = Tags.body

    /// The page's `<title>`.
    public var title: String
    /// The page's language, the `lang` attribute of `<html>`.
    public var lang: String
    /// The attributes of `<body>`.
    public var attributes = HTMLAttributes()
    /// The extra content of `<head>`, such as scripts and stylesheets.
    public var head: HeadContent
    /// The content of `<body>`.
    public var bodyContent: BodyContent

    /// Creates a page with this title, extra `<head>` content and body.
    public init(
        title: String,
        lang: String = "en",
        @HTMLBuilder head: () -> HeadContent,
        @HTMLBuilder body: () -> BodyContent
    ) {
        self.title = title
        self.lang = lang
        self.head = head()
        self.bodyContent = body()
    }

    public static func _render(_ html: Document, into renderer: inout HTMLRenderer) {
        renderer.write(raw: "<!DOCTYPE html>")
        let page = Html {
            Head {
                Meta().charset("utf-8")
                Meta().name("viewport").content("width=device-width, initial-scale=1")
                Title(html.title)
                html.head
                RawHTML(HTMLRenderer.styleMarker)  // where the collected CSS rules go
            }
            HTMLElement<Tags.body, BodyContent>(attributes: html.attributes, content: html.bodyContent)
        }
        .lang(html.lang)
        renderHTML(page, into: &renderer)
    }
}

extension Document where HeadContent == EmptyHTML {
    /// Creates a page with this title and body, and nothing else in `<head>`.
    public init(title: String, lang: String = "en", @HTMLBuilder body: () -> BodyContent) {
        self.init(title: title, lang: lang, head: { EmptyHTML() }, body: body)
    }
}
