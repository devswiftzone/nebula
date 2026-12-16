/// Content that the user shows and hides by clicking its title, with no request.
///
/// ```swift
/// DisclosureGroup("Advanced") {
///     Toggle("Beta features", isOn: settings.beta, action: setBeta)
/// }
/// ```
///
/// It is a `<details>` element, so it works without JavaScript.
public struct DisclosureGroup<Content: HTML>: HTML {
    /// The title, which the user clicks.
    public var title: String
    /// Whether the content shows at first.
    public var isExpanded: Bool
    /// The content.
    public var content: Content

    /// Creates a group of `content` under `title`.
    public init(_ title: String, isExpanded: Bool = false, @HTMLBuilder content: () -> Content) {
        self.title = title
        self.isExpanded = isExpanded
        self.content = content()
    }

    public var body: some HTML {
        Details {
            Summary(title).uiStyle(UIStyle().cursor("pointer").fontWeight(.semibold))
            Div { content }.uiStyle(UIStyle().padding(.top, 8))
        }
        .open(isExpanded)
    }
}

/// A button that opens a list of actions, which closes when one is picked or when
/// the user clicks outside or presses Escape.
///
/// ```swift
/// Menu("Options") {
///     Button("Rename").buttonStyle(.plain).onClick(rename, item.id)
///     Button("Delete").buttonStyle(.plain).onClick(delete, item.id)
/// }
/// ```
///
/// It uses Alpine.js, which `NebulaScripts` loads.
public struct Menu<Content: HTML>: HTML {
    /// The button's text.
    public var title: String
    /// The items.
    public var content: Content

    /// Creates a menu of `content` behind a button labeled `title`.
    public init(_ title: String, @HTMLBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some HTML {
        Div {
            Button(title + " ▾")
                .type("button")
                .aria("haspopup", "menu")
                .xBind("aria-expanded", "nebulaMenu")
                .xOn("click", "nebulaMenu = !nebulaMenu")
                .buttonStyle(.bordered)
            Div { content }
                .role("menu")
                .xShow("nebulaMenu")
                .xTransition()
                .xCloak()
                .xOn("click", "nebulaMenu = false", modifiers: .outside)
                .xOn("click", "nebulaMenu = false")
                .uiStyle(
                    UIStyle()
                        .setting("position", "absolute")
                        .setting("z-index", "10")
                        .setting("top", "calc(100% + 4px)")
                        .setting("left", "0")
                        .setting("min-width", "180px")
                        .setting("display", "flex")
                        .setting("flex-direction", "column")
                        .setting("align-items", "stretch")
                        .setting("gap", "2px")
                        .padding(6)
                        .background(.white)
                        .border(Color("rgb(0 0 0 / 0.1)"))
                        .cornerRadius(10)
                        .shadow(color: Color.black.opacity(0.15), radius: 12, y: 4)
                )
        }
        .xData("{ nebulaMenu: false }")
        .xOn("keydown.escape", "nebulaMenu = false")
        .uiStyle(UIStyle().setting("position", "relative").setting("display", "inline-block"))
    }
}
