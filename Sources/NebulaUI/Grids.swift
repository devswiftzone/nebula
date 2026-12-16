/// The size of a column in a ``LazyVGrid``, or of a row in a ``LazyHGrid``.
public struct GridItem: Sendable, Hashable {
    /// How a column or row is sized.
    public enum Size: Sendable, Hashable {
        /// Always this size.
        case fixed(Length)
        /// A share of the free space, between `minimum` and `maximum`.
        case flexible(minimum: Length = 10, maximum: Length? = nil)
        /// As many columns or rows as fit, each at least `minimum`.
        case adaptive(minimum: Length, maximum: Length? = nil)
    }

    /// The size.
    public var size: Size
    /// The space after this column or row; the grid uses the first one's.
    public var spacing: Length?

    /// A column or row of `size`.
    public init(_ size: Size = .flexible(), spacing: Length? = nil) {
        self.size = size
        self.spacing = spacing
    }

    var track: String {
        switch size {
        case .fixed(let length): length.css
        case .flexible(let minimum, let maximum): "minmax(\(minimum.css), \(maximum?.css ?? "1fr"))"
        case .adaptive(let minimum, let maximum): "repeat(auto-fill, minmax(\(minimum.css), \(maximum?.css ?? "1fr")))"
        }
    }
}

private func template(_ items: [GridItem]) -> String {
    items.isEmpty ? "1fr" : items.map(\.track).joined(separator: " ")
}

/// A grid that fills rows, its columns set by ``GridItem``s.
///
/// ```swift
/// LazyVGrid(columns: [GridItem(.adaptive(minimum: 160))], spacing: 16) {
///     ForEach(photos) { photo in
///         Image(photo.url, alt: photo.caption).resizable().aspectRatio(1, contentMode: .fill)
///     }
/// }
/// ```
///
/// An adaptive column fits as many columns as the width allows, so the grid needs
/// no breakpoints. All the cells are rendered: "lazy" is for SwiftUI's sake.
public struct LazyVGrid<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a grid with `columns`, `spacing` between rows and the columns' spacing between columns.
    public init(
        columns: [GridItem],
        alignment: HorizontalAlignment = .center,
        spacing: Length? = nil,
        @HTMLBuilder content: () -> Child
    ) {
        let style = UIStyle()
            .setting("display", "grid")
            .setting("grid-template-columns", template(columns))
            .setting("justify-items", alignment.grid)
            .setting("column-gap", (columns.first?.spacing ?? defaultSpacing).css)
            .setting("row-gap", (spacing ?? defaultSpacing).css)
        attributes = HTMLAttributes([HTMLAttribute("style", style.css)])
        self.content = content()
    }
}

/// A grid that fills columns, its rows set by ``GridItem``s, and that grows sideways.
public struct LazyHGrid<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a grid with `rows`, `spacing` between columns and the rows' spacing between rows.
    public init(
        rows: [GridItem],
        alignment: VerticalAlignment = .center,
        spacing: Length? = nil,
        @HTMLBuilder content: () -> Child
    ) {
        let style = UIStyle()
            .setting("display", "grid")
            .setting("grid-auto-flow", "column")
            .setting("grid-template-rows", template(rows))
            .setting("align-items", alignment.grid)
            .setting("row-gap", (rows.first?.spacing ?? defaultSpacing).css)
            .setting("column-gap", (spacing ?? defaultSpacing).css)
        attributes = HTMLAttributes([HTMLAttribute("style", style.css)])
        self.content = content()
    }
}

/// A grid of ``GridRow``s whose columns are as wide as their widest cell, like a table.
///
/// ```swift
/// Grid(alignment: .leading, horizontalSpacing: 16) {
///     GridRow { Span("Name"); Span("Ada Lovelace") }
///     GridRow { Span("Born"); Span("1815") }
/// }
/// ```
///
/// Each child of a row is a cell. Cells cannot span columns. It needs ``UIStyles``
/// in the page's `<head>`.
public struct Grid<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a grid of rows.
    public init(
        alignment: Alignment = .center,
        horizontalSpacing: Length? = nil,
        verticalSpacing: Length? = nil,
        @HTMLBuilder content: () -> Child
    ) {
        let horizontal = (horizontalSpacing ?? defaultSpacing).css
        let vertical = (verticalSpacing ?? defaultSpacing).css
        let style = UIStyle()
            .setting("display", "table")
            .setting("border-spacing", "\(horizontal) \(vertical)")
            .setting("margin", "calc(-1 * \(vertical)) calc(-1 * \(horizontal))")
            .setting("--nebula-grid-align", alignment.horizontal.grid)
            .setting("--nebula-grid-valign", alignment.vertical.table)
        attributes = HTMLAttributes([HTMLAttribute("class", "nebula-grid"), HTMLAttribute("style", style.css)])
        self.content = content()
    }
}

/// A row of a ``Grid``.
public struct GridRow<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Child

    /// Creates a row whose children are its cells, placed by `alignment` when given.
    public init(alignment: VerticalAlignment? = nil, @HTMLBuilder content: () -> Child) {
        var style = UIStyle().setting("display", "table-row")
        if let alignment {
            style = style.setting("--nebula-grid-valign", alignment.table)
        }
        attributes = HTMLAttributes([HTMLAttribute("class", "nebula-grid-row"), HTMLAttribute("style", style.css)])
        self.content = content()
    }
}

extension VerticalAlignment {
    var table: String {
        switch self {
        case .top: "top"
        case .center: "middle"
        case .bottom: "bottom"
        case .firstTextBaseline: "baseline"
        }
    }
}

/// The directions a view scrolls in.
public enum Axis: Sendable, Hashable {
    case horizontal
    case vertical

    /// A set of directions.
    public struct Set: OptionSet, Sendable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let horizontal = Set(rawValue: 1)
        public static let vertical = Set(rawValue: 2)
    }
}

/// A view whose content scrolls when it is larger than the view.
///
/// ```swift
/// ScrollView(.horizontal, showsIndicators: false) {
///     HStack { ForEach(items) { Card(item: $0) } }
/// }
///
/// ScrollView { messages }.frame(maxHeight: 300)
/// ```
///
/// A vertical scroll view needs a height or a maximum height, from `frame` or its container.
public struct ScrollView<Child: HTML>: UIContainer {
    public typealias Tag = Tags.div
    public var attributes: HTMLAttributes
    public var content: Div<Child>

    /// Creates a view that scrolls `content` along `axes`.
    public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @HTMLBuilder content: () -> Child) {
        var style = UIStyle()
            .setting("overflow-x", axes.contains(.horizontal) ? "auto" : "hidden")
            .setting("overflow-y", axes.contains(.vertical) ? "auto" : "hidden")
            .setting("overscroll-behavior", "contain")
        if !showsIndicators {
            style = style.setting("scrollbar-width", "none")
        }
        attributes = HTMLAttributes([HTMLAttribute("style", style.css)])
        // Sideways, the content keeps its width instead of shrinking to the view.
        var inner = UIStyle()
        if axes.contains(.horizontal) {
            inner = inner.setting("width", "max-content").setting("min-width", "100%")
        }
        self.content = Div { content() }.uiStyle(inner)
    }
}
