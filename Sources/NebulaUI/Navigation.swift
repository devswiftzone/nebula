// Navigation between pages without reloading them. A `NavigationLink` fetches the
// next page with htmx, swaps the `NavigationStack` in it for the one on screen,
// and pushes the URL, so Back, Forward, reloads and shared links all work. Without
// JavaScript it is a plain link.

/// The part of a page that a ``NavigationLink`` replaces.
///
/// ```swift
/// Document(title: note.title) { NebulaScripts(); UIStyles() } body: {
///     NavigationStack {
///         NavigationLink("All notes", destination: "/notes")
///         NoteView(note: note)
///     }
/// }
/// ```
///
/// Every page the links lead to has a stack with the same `id`. The server sends
/// the whole page, as for a normal visit; htmx keeps the stack and the page's title.
/// While the next page loads, the stack dims.
public struct NavigationStack<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// The default `id` of a stack.
    public static var defaultID: String { "nebula-navigation" }

    /// A stack with this `id`, which its links name.
    public init(id: String = "nebula-navigation", @HTMLBuilder content: () -> Child) {
        attributes = HTMLAttributes([HTMLAttribute("id", id)])
        self.content = content()
        self = uiStyle(UIStyle().setting("transition", "opacity 0.15s ease"))
            .style(when: .custom(selector: ".htmx-request")) { $0.opacity(0.6) }
    }
}

/// A link to another page that replaces the ``NavigationStack`` instead of
/// reloading the page.
///
/// ```swift
/// NavigationLink("Settings", destination: "/settings")
/// NavigationLink(destination: "/notes/\(note.id)") { NoteRow(note: note) }
/// NavigationLink("Home", destination: "/").current(page == .home)
/// ```
///
/// Mark the link to the page on screen with `current(_:)`, and style it with
/// `style(when: .current)`. Put links that need it inside the stack, so they are
/// replaced with it.
public struct NavigationLink<Label: HTML>: PrimitiveHTML, AttributedHTML {
    public typealias Tag = Tags.a
    public var attributes: HTMLAttributes
    var label: Label

    /// A link to `destination` showing `label`, for the stack with the `stack` id.
    public init(destination: String, stack: String = "nebula-navigation", @HTMLBuilder label: () -> Label) {
        attributes = HTMLAttributes([
            HTMLAttribute("href", destination),
            HTMLAttribute("hx-get", destination),
            HTMLAttribute("hx-target", "#" + stack),
            HTMLAttribute("hx-select", "#" + stack),
            HTMLAttribute("hx-swap", "outerHTML show:window:top"),
            HTMLAttribute("hx-push-url", "true"),
            HTMLAttribute("hx-indicator", "#" + stack),
        ])
        self.label = label()
    }

    /// Marks the link as the one to the page on screen, with `aria-current="page"`.
    public func current(_ isCurrent: Bool = true) -> Self {
        isCurrent ? attribute("aria-current", "page") : self
    }

    public static func _render(_ html: Self, into renderer: inout HTMLRenderer) {
        HTMLElement<Tags.a, Label>._render(
            HTMLElement(attributes: html.attributes, content: html.label), into: &renderer)
    }
}

extension NavigationLink where Label == Text {
    /// A link to `destination` titled `title`, for the stack with the `stack` id.
    public init(_ title: String, destination: String, stack: String = "nebula-navigation") {
        self.init(destination: destination, stack: stack) { Text(title) }
    }
}

extension StyleCondition {
    /// The link leads to the page on screen: `aria-current="page"`, which
    /// `NavigationLink.current(_:)` sets.
    public static let current = StyleCondition(selector: #"[aria-current="page"]"#)
}
