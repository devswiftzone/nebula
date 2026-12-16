/// A switch that turns something on or off.
///
/// With an action, the switch runs it with the new value, and the server sends the
/// new state back, usually to every open page with a `LiveHub`:
///
/// ```swift
/// let setNotifications = Action("settings.notifications", input: Bool.self) { isOn, _ in
///     let settings = await store.setNotifications(isOn)
///     await LiveHub.shared.send(.settings) { SettingsCard(settings: settings) }
/// }
///
/// Toggle("Notifications", isOn: settings.notifications, action: setNotifications)
/// ```
///
/// With a `name`, it is a checkbox in a form, sent as `true` when it is on.
public struct Toggle: HTML {
    /// The label.
    public var title: String
    /// Whether it is on.
    public var isOn: Bool
    private var action: Action<Bool>?
    private var name: String?
    private var isDisabled = false

    /// A switch that runs `action` with the new value when it is clicked.
    public init(_ title: String, isOn: Bool, action: Action<Bool>) {
        self.title = title
        self.isOn = isOn
        self.action = action
    }

    /// A checkbox in a form, sent under `name` as `true` when it is on.
    public init(_ title: String, isOn: Bool, name: String) {
        self.title = title
        self.isOn = isOn
        self.name = name
    }

    /// Keeps the user from changing it.
    public func disabled(_ isDisabled: Bool = true) -> Self {
        var copy = self
        copy.isDisabled = isDisabled
        return copy
    }

    public var body: some HTML {
        if let action {
            Button {
                Span(title)
                Span {
                    Span {}.uiStyle(thumb)
                }
                .attribute("aria-hidden", "true")
                .uiStyle(track)
            }
            .type("button")
            .role("switch")
            .aria("checked", isOn ? "true" : "false")
            .aria("label", title)
            .uiStyle(container)
            .on(.click, action, value: String(!isOn))
            .disabled(isDisabled)
            .pressedState()
            .focusRing()
        } else {
            Label {
                Input()
                    .type("checkbox")
                    .name(name ?? "")
                    .value("true")
                    .checked(isOn)
                    .disabled(isDisabled)
                    .uiStyle(UIStyle().frame(width: 18, height: 18).setting("accent-color", Color.accentColor.css))
                Span(title)
            }
            .uiStyle(UIStyle().setting("display", "inline-flex").setting("align-items", "center").setting("gap", "8px"))
        }
    }

    private var container: UIStyle {
        var style = ButtonStyle.plain.base.setting("gap", "12px").setting("justify-content", "space-between")
        if isDisabled {
            style = style.opacity(0.5).cursor("not-allowed")
        }
        return style
    }

    private var track: UIStyle {
        UIStyle()
            .setting("position", "relative")
            .setting("flex", "none")
            .frame(width: 42, height: 24)
            .cornerRadius(12)
            .background(isOn ? .accentColor : Color("rgb(120 120 128 / 0.32)"))
            .setting("transition", "background-color 0.2s ease")
    }

    private var thumb: UIStyle {
        UIStyle()
            .setting("position", "absolute")
            .setting("top", "2px")
            .setting("left", isOn ? "20px" : "2px")
            .frame(width: 20, height: 20)
            .cornerRadius(10)
            .background(.white)
            .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
            .setting("transition", "left 0.2s ease")
    }
}
