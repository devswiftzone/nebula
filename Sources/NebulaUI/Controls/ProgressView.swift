/// A bar that shows how far a task has come, or that one is under way.
///
/// ```swift
/// ProgressView("Uploading", value: 0.4)
/// ProgressView(value: 7, total: 10)
/// ProgressView("Loading")   // no known end
/// ```
///
/// The bar has no known end needs ``UIStyles`` in the page's `<head>`, for its animation.
public struct ProgressView: HTML {
    /// The label, shown above the bar.
    public var title: String?
    /// How much is done, from 0 to `total`, or `nil` when there is no known end.
    public var value: Double?
    /// The value when the task is done.
    public var total: Double

    /// A bar filled to `value` out of `total`.
    public init(_ title: String? = nil, value: Double, total: Double = 1) {
        self.title = title
        self.value = value
        self.total = total
    }

    /// A bar that shows a task under way, with no known end.
    public init(_ title: String? = nil) {
        self.title = title
        self.value = nil
        self.total = 1
    }

    public var body: some HTML {
        Div {
            if let title {
                Span(title)
            }
            bar
        }
        .uiStyle(
            UIStyle().setting("display", "flex").setting("flex-direction", "column").setting("gap", "4px")
                .setting("width", "100%")
        )
    }

    private var fraction: Double? {
        guard let value, total > 0 else { return nil }
        return min(max(value / total, 0), 1)
    }

    private var bar: some HTML {
        var track = Div {
            if let fraction {
                Div {}.uiStyle(
                    UIStyle().setting("width", format((fraction * 1000).rounded() / 10) + "%").setting("height", "100%")
                        .background(.accentColor).setting("transition", "width 0.2s ease")
                )
            } else {
                Div {}
                    .class("nebula-progress-indeterminate")
                    .uiStyle(UIStyle().setting("width", "40%").setting("height", "100%").background(.accentColor))
            }
        }
        .role("progressbar")
        .uiStyle(
            UIStyle().frame(height: 6).cornerRadius(3).background(Color("rgb(120 120 128 / 0.2)"))
                .setting("overflow", "hidden")
        )
        if let title {
            track = track.aria("label", title)
        }
        if let value {
            track = track.aria("valuemin", "0").aria("valuemax", format(total))
                .aria("valuenow", format(min(max(value, 0), total)))
        }
        return track
    }
}
