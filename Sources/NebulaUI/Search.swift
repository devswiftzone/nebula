// Search: a field that runs a server action as the user types. The server filters
// and answers with the results, for the target the field names.

/// A search field that runs an action with what the user typed, once they pause.
///
/// ```swift
/// let search = Action(responding: "todos.search", input: String.self) { query, _ in
///     .html { TodoList(todos: await store.matching(query)) }
/// }
///
/// SearchField(text: query, prompt: "Search to-dos", action: search, target: "#todos")
/// ```
///
/// The field is an `<input type="search">` named `value`, so the action receives
/// the text. It runs the action when the user stops typing for `delay`, or presses
/// Enter or clears the field; a newer search cancels one still running. Without a
/// `target`, the action's answer is not swapped in, so it must send its HTML
/// through a `LiveHub`, to every page.
public struct SearchField: HTML {
    /// The text in the field.
    public var text: String
    /// The text shown in the empty field, which is also its accessible label.
    public var prompt: String
    private var action: Action<String>
    private var target: HXTarget?
    private var swap: HXSwap
    private var delay: Duration

    /// A search field that runs `action` and puts its answer in `target`.
    public init(
        text: String = "",
        prompt: String = "Search",
        action: Action<String>,
        target: HXTarget? = nil,
        swap: HXSwap = .outerHTML,
        delay: Duration = .milliseconds(300)
    ) {
        self.text = text
        self.prompt = prompt
        self.action = action
        self.target = target
        self.swap = swap
        self.delay = delay
    }

    public var body: some HTML {
        Input()
            .type("search")
            .name("value")
            .value(text)
            .placeholder(prompt)
            .aria("label", prompt)
            .attribute("autocomplete", "off")
            .on(UIEvent(UIEvent.input(delay: delay).trigger + ", search"), action, target: target, swap: swap)
            .hxSync("this:replace")
            .uiStyle(
                UIStyle().setting("width", "100%").setting("box-sizing", "border-box").padding(.vertical, 8)
                    .padding(.horizontal, 12).setting("border", "none").cornerRadius(10)
                    .background(Color("rgb(120 120 128 / 0.12)")).setting("font", "inherit")
                    .setting("color", "inherit")
            )
            .focusRing()
    }
}

extension HTML {
    /// Puts a ``SearchField`` above the view, such as a list.
    ///
    /// ```swift
    /// Live(.todos) { TodoList(todos: todos) }
    ///     .searchable(prompt: "Search to-dos", action: search, target: "#todos")
    /// ```
    ///
    /// Put it outside the part the answer replaces, so the field keeps its text and
    /// focus while the results change.
    public func searchable(
        text: String = "",
        prompt: String = "Search",
        action: Action<String>,
        target: HXTarget? = nil,
        swap: HXSwap = .outerHTML
    ) -> VStack<TupleHTML<SearchField, Self>> {
        VStack(alignment: .leading, spacing: 12) {
            SearchField(text: text, prompt: prompt, action: action, target: target, swap: swap)
            self
        }
        .uiStyle(UIStyle().setting("align-items", "stretch"))
    }
}
