/// A tab of a ``TabView``: a title and the content it shows.
public struct Tab {
    /// The title on the tab.
    public var title: String
    /// What tells the tab apart, for `TabView(selection:)`.
    public var value: String?
    let content: AnyHTML

    /// A tab titled `title` that shows `content`. `value` names it for the
    /// tab view's `selection`; by default tabs are told apart by position.
    public init<Content: HTML>(_ title: String, value: String? = nil, @HTMLBuilder content: () -> Content) {
        self.title = title
        self.value = value
        self.content = AnyHTML(content())
    }
}

/// Collects the tabs of a ``TabView``.
@resultBuilder
public enum TabBuilder {
    public static func buildExpression(_ tab: Tab) -> [Tab] { [tab] }
    public static func buildBlock(_ tabs: [Tab]...) -> [Tab] { tabs.flatMap { $0 } }
    public static func buildOptional(_ tabs: [Tab]?) -> [Tab] { tabs ?? [] }
    public static func buildEither(first tabs: [Tab]) -> [Tab] { tabs }
    public static func buildEither(second tabs: [Tab]) -> [Tab] { tabs }
    public static func buildArray(_ tabs: [[Tab]]) -> [Tab] { tabs.flatMap { $0 } }
}

/// Tabs that switch content in the browser, with no request.
///
/// ```swift
/// TabView(selection: "profile") {
///     Tab("Profile", value: "profile") { ProfileForm() }
///     Tab("Billing", value: "billing") { BillingForm() }
/// }
/// ```
///
/// Every tab's content is in the page; the chosen one shows. The tabs follow the
/// ARIA tabs pattern: arrow keys move between them, and screen readers announce
/// them as tabs. It needs Alpine.js, which `NebulaScripts` loads; before Alpine
/// starts, the selected tab shows.
///
/// Give each tab view on a page its own `id`, which its elements' ids start with.
public struct TabView: HTML {
    private var id: String?
    private var selection: String?
    private var tabs: [Tab]

    /// Tabs, with the one whose value is `selection` chosen, or the first.
    public init(id: String? = nil, selection: String? = nil, @TabBuilder tabs: () -> [Tab]) {
        self.id = id
        self.selection = selection
        self.tabs = tabs()
    }

    private var values: [String] {
        tabs.indices.map { tabs[$0].value ?? String($0) }
    }

    public var body: some HTML {
        let values = values
        let baseID = id ?? HTMLAttribute.generatedClassName(for: tabs.map(\.title).joined(separator: "\u{1f}"))
        let initial = selection.flatMap { values.contains($0) ? $0 : nil } ?? values.first ?? ""
        let list = "[" + values.map(\.javaScriptLiteral).joined(separator: ", ") + "]"
        let move = { (step: String) in
            "nebulaTab = nebulaTabs[(nebulaTabs.indexOf(nebulaTab) + \(step)) % nebulaTabs.length]; "
                + "$nextTick(() => $el.querySelector('[aria-selected=true]').focus())"
        }
        return Div {
            Div {
                ForEach(Array(tabs.indices)) { index in
                    tabButton(index, value: values[index], baseID: baseID, isInitial: values[index] == initial)
                }
            }
            .role("tablist")
            .attribute("x-on:keydown.arrow-right.prevent", move("1"))
            .attribute("x-on:keydown.arrow-left.prevent", move("nebulaTabs.length - 1"))
            .uiStyle(
                UIStyle().setting("display", "flex").setting("gap", "4px")
                    .setting("border-bottom", "1px solid " + Color.separator.css)
                    .setting("overflow-x", "auto")
            )
            ForEach(Array(tabs.indices)) { index in
                Div { tabs[index].content }
                    .role("tabpanel")
                    .id("\(baseID)-panel-\(index)")
                    .aria("labelledby", "\(baseID)-tab-\(index)")
                    .attribute("tabindex", "0")
                    .attribute("x-show", ClientCondition.equals("nebulaTab", values[index]).expression)
                    .uiStyle(values[index] == initial ? UIStyle() : UIStyle().setting("display", "none"))
                    .uiStyle(UIStyle().padding(.top, 12))
            }
        }
        .clientState("nebulaTab", initial)
        .merging(entry: "nebulaTabs: " + list, intoObject: "x-data")
    }

    private func tabButton(_ index: Int, value: String, baseID: String, isInitial: Bool) -> some HTML {
        let selected = ClientCondition.equals("nebulaTab", value)
        let selectedStyle = UIStyle().foregroundStyle(.accentColor)
            .setting("border-bottom-color", Color.accentColor.css)
        let selectedClass = StyleCondition.state(selected).rule(for: selectedStyle).className
        return Button(tabs[index].title)
            .type("button")
            .role("tab")
            .id("\(baseID)-tab-\(index)")
            .aria("controls", "\(baseID)-panel-\(index)")
            .aria("selected", isInitial ? "true" : "false")
            .attribute("tabindex", isInitial ? "0" : "-1")
            .attribute("x-bind:aria-selected", selected.expression)
            .attribute("x-bind:tabindex", "\(selected.expression) ? 0 : -1")
            .sets("nebulaTab", to: value)
            .uiStyle(
                ButtonStyle.plain.base
                    .padding(.vertical, 8).padding(.horizontal, 12)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondaryLabel)
                    .setting("border-bottom", "2px solid transparent")
                    .setting("margin-bottom", "-1px")
                    .setting("white-space", "nowrap")
            )
            .style(when: .state(selected)) { _ in selectedStyle }
            .class(selectedClass, when: isInitial)  // Alpine keeps it in step once it starts
            .style(when: .hover.and(.custom(selector: #"[aria-selected="false"]"#))) { $0.foregroundStyle(.label) }
            .focusRing()
    }
}
