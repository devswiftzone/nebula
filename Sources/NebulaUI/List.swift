// Lists: rows and sections, styled as a whole. There is no environment to carry
// the list's style down to its rows, so the style is a set of CSS rules for the
// list's generated class that select its rows, sections, headers and footers by
// their fixed classes. A `Section` therefore looks right in any list, or in a form.

/// One row or section of a ``List`` or a `Section`, as ``ListBuilder`` collects it.
public struct ListItem {
    let content: AnyHTML
    var rowAttributes: HTMLAttributes
    let isSection: Bool

    init(_ content: some HTML, rowAttributes: HTMLAttributes = HTMLAttributes(), isSection: Bool = false) {
        self.content = AnyHTML(content)
        self.rowAttributes = rowAttributes
        self.isSection = isSection
    }

    /// The `<li>` that holds the item.
    var element: HTMLElement<Tags.li, AnyHTML> {
        var attributes = HTMLAttributes([HTMLAttribute("class", isSection ? "nebula-list-section" : "nebula-row")])
        for attribute in rowAttributes {
            attributes.set(attribute)
        }
        return HTMLElement(attributes: attributes, content: content)
    }
}

/// Builds the rows of a ``List`` or a `Section`: each view is a row, and a
/// `Section` in a list is a group of rows. A `ForEach` or a `for` loop gives a row
/// for each element.
@resultBuilder
public enum ListBuilder {
    public static func buildExpression(_ content: some HTML) -> [ListItem] {
        if let row = content as? any ListRowConvertible {
            return [row.listItem]
        }
        return [ListItem(content)]
    }

    public static func buildExpression(_ section: HTMLElement<Tags.section, SectionContent>) -> [ListItem] {
        [ListItem(section, isSection: true)]
    }

    public static func buildExpression<Data, Child>(_ rows: ForEach<Data, Child>) -> [ListItem] {
        rows.data.flatMap { buildExpression(rows.content($0)) }
    }

    public static func buildExpression(_ text: String) -> [ListItem] { [ListItem(Text(text))] }

    public static func buildBlock(_ items: [ListItem]...) -> [ListItem] { items.flatMap { $0 } }
    public static func buildOptional(_ items: [ListItem]?) -> [ListItem] { items ?? [] }
    public static func buildEither(first items: [ListItem]) -> [ListItem] { items }
    public static func buildEither(second items: [ListItem]) -> [ListItem] { items }
    public static func buildArray(_ items: [[ListItem]]) -> [ListItem] { items.flatMap { $0 } }
    public static func buildLimitedAvailability(_ items: [ListItem]) -> [ListItem] { items }
}

/// Rows in a column, with separators, grouped in sections.
///
/// ```swift
/// List {
///     Section("Account") {
///         LabeledContent("Name", value: user.name)
///         LabeledContent("Plan", value: "Pro")
///     }
///     Section("Inbox", footer: "Messages older than a year are archived.") {
///         ForEach(folders) { folder in
///             Text(folder.name).badge(folder.unread)
///         }
///     }
/// }
/// .listStyle(.insetGrouped)
/// ```
///
/// A list is a `<ul>` with a `<li>` for each row or section. Its look comes from
/// ``listStyle(_:)``: CSS rules that travel with the list, so it needs no style sheet.
public struct List: HTML, AttributedHTML {
    public typealias Tag = Tags.ul
    public var attributes = HTMLAttributes()
    private var items: [ListItem]
    private var style = ListStyle.automatic

    /// A list of the rows and sections the builder gives.
    public init(@ListBuilder content: () -> [ListItem]) {
        items = content()
    }

    /// A list with a row for each element of `data`.
    ///
    /// ```swift
    /// List(todos) { todo in
    ///     TodoRow(todo: todo)
    /// }
    /// ```
    public init<Data: Sequence, Row: HTML>(_ data: Data, @HTMLBuilder row: (Data.Element) -> Row) {
        items = data.flatMap { ListBuilder.buildExpression(row($0)) }
    }

    /// Sets how the list looks.
    public func listStyle(_ style: ListStyle) -> Self {
        var copy = self
        copy.style = style
        return copy
    }

    public var body: some HTML {
        let className = style.className
        var attributes = HTMLAttributes([
            HTMLAttribute("role", "list"),
            HTMLAttribute("class", "nebula-list " + className),
            .styleRule(className, style.rule(for: className)),
        ])
        for attribute in self.attributes {
            attributes.set(attribute)
        }
        let items = style.groupsRows ? Self.grouped(items) : items
        return HTMLElement<Tags.ul, ForEach<[ListItem], HTMLElement<Tags.li, AnyHTML>>>(
            attributes: attributes,
            content: ForEach(items) { $0.element }
        )
    }

    /// The items with every run of rows outside a section put in a section of its own.
    private static func grouped(_ items: [ListItem]) -> [ListItem] {
        var result: [ListItem] = []
        var run: [ListItem] = []
        func endRun() {
            guard !run.isEmpty else { return }
            let section = HTMLElement<Tags.section, SectionContent>(
                attributes: HTMLAttributes([HTMLAttribute("class", "nebula-section")]),
                content: SectionContent(header: nil, items: run, footer: nil)
            )
            result.append(ListItem(section, isSection: true))
            run = []
        }
        for item in items {
            if item.isSection {
                endRun()
                result.append(item)
            } else {
                run.append(item)
            }
        }
        endRun()
        return result
    }
}

/// How a ``List``, and the sections in it, look.
public struct ListStyle: Sendable, Hashable {
    private enum Kind: String, Sendable {
        case plain, inset, insetGrouped, sidebar
    }

    private let kind: Kind

    /// Rows edge to edge, with separators, and section headers above them.
    public static let plain = ListStyle(kind: .plain)
    /// Like ``plain``, in one rounded card.
    public static let inset = ListStyle(kind: .inset)
    /// Each section in a rounded card of its own, with its header above it and its
    /// footer below. Rows outside a section share a card.
    public static let insetGrouped = ListStyle(kind: .insetGrouped)
    /// Compact rows without separators, for navigation: the row with the current
    /// page's link (`aria-current="page"`) is highlighted in the tint.
    public static let sidebar = ListStyle(kind: .sidebar)
    /// The style lists have when given none: ``insetGrouped``.
    public static let automatic = insetGrouped

    var groupsRows: Bool { kind == .insetGrouped }

    var className: String { HTMLAttribute.generatedClassName(for: "nebula-list|" + kind.rawValue) }

    /// The CSS of the style, for the list with class `className`.
    func rule(for className: String) -> String {
        let list = "." + className
        let secondaryLabel = Color.secondaryLabel.css
        var css =
            "\(list),\(list) ul{list-style:none;margin:0;padding:0}"
            + "\(list) .nebula-section{margin:0}"
            + "\(list) .nebula-section-header{margin:0;font-size:13px;font-weight:400;line-height:1.4;"
            + "text-transform:uppercase;letter-spacing:.02em;color:\(secondaryLabel)}"
            + "\(list) .nebula-section-footer{font-size:13px;line-height:1.4;color:\(secondaryLabel)}"
        if kind != .sidebar {
            css +=
                "\(list) .nebula-row{position:relative;padding:11px 16px}"
                + "\(list) .nebula-row+.nebula-row::before{content:\"\";position:absolute;inset-block-start:0;"
                + "inset-inline:16px 0;border-block-start:1px solid \(Color.separator.css)}"
                + "\(list) .nebula-row[data-separator=hidden]::before,"
                + "\(list) .nebula-row[data-separator=hidden]+.nebula-row::before{display:none}"
        }
        switch kind {
        case .plain:
            css +=
                "\(list) .nebula-section-header{padding:20px 16px 6px}"
                + "\(list) .nebula-section-footer{padding:6px 16px 12px}"
        case .inset:
            css +=
                "\(list){background-color:\(Color.secondaryBackground.css);border-radius:12px;overflow:hidden}"
                + "\(list) .nebula-section-header{padding:16px 16px 6px}"
                + "\(list) .nebula-section-footer{padding:6px 16px 12px}"
        case .insetGrouped:
            css +=
                "\(list){display:flex;flex-direction:column;gap:24px}"
                + "\(list) .nebula-section-header{padding:0 16px 6px}"
                + "\(list) .nebula-section-footer{padding:6px 16px 0}"
                + "\(list) .nebula-section-rows{background-color:\(Color.secondaryBackground.css);"
                + "border-radius:12px;overflow:hidden}"
        case .sidebar:
            css +=
                "\(list) .nebula-row{padding:7px 10px;border-radius:8px}"
                + "\(list) .nebula-row a{color:inherit;text-decoration:none}"
                + "\(list) .nebula-section-header{padding:16px 10px 4px;text-transform:none;letter-spacing:0;"
                + "font-size:12px;font-weight:600}"
                + "@media (hover:hover){\(list) .nebula-row:hover{background-color:rgb(120 120 128 / 0.12)}}"
                + "\(list) .nebula-row:has([aria-current=page]){background-color:\(Color.accent(15).css);"
                + "color:\(Color.accentColor.css);font-weight:500}"
        }
        return css
    }
}

// MARK: - Sections

/// What a `Section` made by NebulaUI holds: its header, its rows and its footer.
public struct SectionContent: PrimitiveHTML {
    let header: AnyHTML?
    let items: [ListItem]
    let footer: AnyHTML?

    public static func _render(_ html: SectionContent, into renderer: inout HTMLRenderer) {
        if let header = html.header {
            AnyHTML._render(header, into: &renderer)
        }
        if !html.items.isEmpty {
            let rows = HTMLElement<Tags.ul, ForEach<[ListItem], HTMLElement<Tags.li, AnyHTML>>>(
                attributes: HTMLAttributes([
                    HTMLAttribute("role", "list"), HTMLAttribute("class", "nebula-section-rows"),
                ]),
                content: ForEach(html.items) { $0.element }
            )
            HTMLElement._render(rows, into: &renderer)
        }
        if let footer = html.footer {
            AnyHTML._render(footer, into: &renderer)
        }
    }
}

extension HTMLElement where Tag == Tags.section, Child == SectionContent {
    /// A group of rows with a header, and a footer below them, in a ``List`` or a form.
    ///
    /// ```swift
    /// Section("Notifications", footer: "We never send more than one a day.") {
    ///     Toggle("Email", isOn: settings.email, name: "email")
    /// }
    /// ```
    ///
    /// The header is an `<h3>`. Pass an empty header for a section without one.
    public init(_ header: String, footer: String? = nil, @ListBuilder content: () -> [ListItem]) {
        self.init(
            header: header.isEmpty ? nil : AnyHTML(H3(header).class("nebula-section-header")),
            footer: footer.map { text in AnyHTML(Footer { Text(text) }.class("nebula-section-footer")) },
            items: content()
        )
    }

    /// A group of rows with a footer below them and no header.
    public init(footer: String, @ListBuilder content: () -> [ListItem]) {
        self.init("", footer: footer, content: content)
    }

    /// A group of rows with a header of your own, in a `<header>`.
    public init<Header: HTML>(@ListBuilder content: () -> [ListItem], @HTMLBuilder header: () -> Header) {
        self.init(
            header: AnyHTML(HTMLElement<Tags.header, Header>(content: header).class("nebula-section-header")),
            footer: nil,
            items: content()
        )
    }

    /// A group of rows with a header and a footer of your own.
    public init<Header: HTML, Footer: HTML>(
        @ListBuilder content: () -> [ListItem],
        @HTMLBuilder header: () -> Header,
        @HTMLBuilder footer: () -> Footer
    ) {
        self.init(
            header: AnyHTML(HTMLElement<Tags.header, Header>(content: header).class("nebula-section-header")),
            footer: AnyHTML(HTMLElement<Tags.footer, Footer>(content: footer).class("nebula-section-footer")),
            items: content()
        )
    }

    private init(header: AnyHTML?, footer: AnyHTML?, items: [ListItem]) {
        self.init(
            attributes: HTMLAttributes([HTMLAttribute("class", "nebula-section")]),
            content: SectionContent(header: header, items: items, footer: footer)
        )
    }
}

// MARK: - Rows

/// Whether something shows, for modifiers such as `listRowSeparator(_:)`.
public enum Visibility: Sendable, Hashable {
    /// As the style decides.
    case automatic
    /// Shown.
    case visible
    /// Hidden.
    case hidden
}

/// Something a ``ListBuilder`` turns into a row with attributes of its own.
protocol ListRowConvertible {
    var listItem: ListItem { get }
}

/// A view with settings for the list row it is in, from `listRowSeparator(_:)`,
/// `listRowBackground(_:)` or `listRowInsets(_:)`.
///
/// The settings apply to the row's `<li>`. Outside a list the view renders as it
/// is. Put them last: other modifiers after them wrap the view and hide them from
/// the list.
public struct ListRow<Content: HTML>: HTML, ListRowConvertible {
    let content: Content
    var rowAttributes: HTMLAttributes

    public var body: Content { content }

    var listItem: ListItem { ListItem(content, rowAttributes: rowAttributes) }

    fileprivate func setting(_ attribute: HTMLAttribute) -> Self {
        var copy = self
        copy.rowAttributes.set(attribute)
        return copy
    }

    /// Shows or hides the separators above and below the row.
    public func listRowSeparator(_ visibility: Visibility) -> Self {
        visibility == .hidden ? setting(HTMLAttribute("data-separator", "hidden")) : self
    }

    /// Fills the row's background with `color`.
    public func listRowBackground(_ color: Color) -> Self {
        setting(HTMLAttribute("style", UIStyle().background(color).css))
    }

    /// Sets the space between the row's edges and its content.
    public func listRowInsets(_ insets: EdgeInsets) -> Self {
        setting(HTMLAttribute("style", UIStyle().padding(insets).css))
    }

    /// Shows `count` at the end of the row; zero shows nothing.
    public func badge(_ count: Int) -> ListRow<Badged<Content>> {
        ListRow<Badged<Content>>(content: content.badge(count), rowAttributes: rowAttributes)
    }

    /// Shows `label` at the end of the row; `nil` shows nothing.
    public func badge(_ label: String?) -> ListRow<Badged<Content>> {
        ListRow<Badged<Content>>(content: content.badge(label), rowAttributes: rowAttributes)
    }
}

extension HTML {
    /// Shows or hides the separators above and below the list row the view is in.
    public func listRowSeparator(_ visibility: Visibility) -> ListRow<Self> {
        ListRow(content: self, rowAttributes: HTMLAttributes()).listRowSeparator(visibility)
    }

    /// Fills the background of the list row the view is in.
    public func listRowBackground(_ color: Color) -> ListRow<Self> {
        ListRow(content: self, rowAttributes: HTMLAttributes()).listRowBackground(color)
    }

    /// Sets the space between the edges of the list row the view is in and the view.
    public func listRowInsets(_ insets: EdgeInsets) -> ListRow<Self> {
        ListRow(content: self, rowAttributes: HTMLAttributes()).listRowInsets(insets)
    }

    /// Shows `count` at the trailing end of the view, as in a list row: the number
    /// of unread messages, say. Zero shows nothing.
    ///
    /// ```swift
    /// Text("Inbox").badge(unread)
    /// ```
    public func badge(_ count: Int) -> Badged<Self> {
        badge(count == 0 ? nil : String(count))
    }

    /// Shows `label` at the trailing end of the view, as in a list row. `nil` shows nothing.
    public func badge(_ label: String?) -> Badged<Self> {
        Badged(content: self, label: label)
    }
}

/// A view with a badge at its trailing end, from `badge(_:)`.
public struct Badged<Content: HTML>: HTML {
    let content: Content
    let label: String?

    public var body: some HTML {
        HStack(spacing: 12) {
            Div { content }.uiStyle(UIStyle().setting("flex", "1 1 auto").setting("min-width", "0"))
            if let label {
                Span(label).uiStyle(
                    UIStyle().padding(.vertical, 1).padding(.horizontal, 8).cornerRadius(999)
                        .background(Color("rgb(120 120 128 / 0.16)")).foregroundStyle(.secondaryLabel)
                        .font(.footnote).setting("font-variant-numeric", "tabular-nums")
                )
            }
        }
    }
}

// MARK: - Rows' content

/// A label with a value beside it, as in a settings row.
///
/// ```swift
/// LabeledContent("Version", value: "1.2.0")
/// LabeledContent("Storage") { ProgressView(value: 0.4) }
/// ```
///
/// The label is at the leading edge and the value, in the secondary color, at the trailing one.
public struct LabeledContent<Content: HTML>: HTML {
    /// The label.
    public var title: String
    private var content: Content

    /// A label with the view the builder gives as its value.
    public init(_ title: String, @HTMLBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some HTML {
        HStack(spacing: 16) {
            Span(title)
            Span { content }.uiStyle(
                UIStyle().foregroundStyle(.secondaryLabel).multilineTextAlignment(.trailing)
                    .setting("margin-inline-start", "auto")
            )
        }
    }
}

extension LabeledContent where Content == Text {
    /// A label with a text value.
    public init(_ title: String, value: String) {
        self.init(title) { Text(value) }
    }
}

/// What to show where there is nothing to show: an empty list, or a search with no
/// results.
///
/// ```swift
/// if todos.isEmpty {
///     ContentUnavailableView("No to-dos", description: "Add one above.") {
///         Icon(.listTodo)
///     }
/// }
/// ```
///
/// The icon, if any, is drawn large in the secondary color and hidden from screen readers.
public struct ContentUnavailableView<IconContent: HTML, Actions: HTML>: HTML {
    /// The title.
    public var title: String
    /// The text below the title.
    public var description: String?
    private var icon: IconContent
    private var actions: Actions

    /// A title, a description, an icon and buttons below them.
    public init(
        _ title: String,
        description: String? = nil,
        @HTMLBuilder icon: () -> IconContent,
        @HTMLBuilder actions: () -> Actions
    ) {
        self.title = title
        self.description = description
        self.icon = icon()
        self.actions = actions()
    }

    public var body: some HTML {
        VStack(spacing: 6) {
            if IconContent.self != EmptyHTML.self {
                Div { icon }
                    .attribute("aria-hidden", "true")
                    .uiStyle(
                        UIStyle().foregroundStyle(.secondaryLabel).setting("font-size", "40px")
                            .setting("line-height", "1").padding(.bottom, 6)
                    )
            }
            P(title).uiStyle(UIStyle().setting("margin", "0").font(.headline).foregroundStyle(.label))
            if let description {
                P(description).uiStyle(
                    UIStyle().setting("margin", "0").font(.subheadline).foregroundStyle(.secondaryLabel)
                )
            }
            if Actions.self != EmptyHTML.self {
                Div { actions }.padding(.top, 8)
            }
        }
        .padding(.vertical, 32)
        .padding(.horizontal, 16)
        .multilineTextAlignment(.center)
    }
}

extension ContentUnavailableView where IconContent == EmptyHTML, Actions == EmptyHTML {
    /// A title and a description.
    public init(_ title: String, description: String? = nil) {
        self.init(title, description: description, icon: { EmptyHTML() }, actions: { EmptyHTML() })
    }
}

extension ContentUnavailableView where Actions == EmptyHTML {
    /// A title, a description and an icon.
    public init(_ title: String, description: String? = nil, @HTMLBuilder icon: () -> IconContent) {
        self.init(title, description: description, icon: icon, actions: { EmptyHTML() })
    }
}
