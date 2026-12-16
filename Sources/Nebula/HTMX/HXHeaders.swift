/// The htmx headers of a request, read in any server framework.
///
/// NebulaVapor and NebulaHummingbird add a `request.htmx` property that gives
/// you this. Use it to send only a fragment when htmx asks for one:
///
/// ```swift
/// if request.htmx.isRequest {
///     return HTMLResponse { TodoList(todos) }
/// }
/// return HTMLResponse { TodoPage(todos) }
/// ```
public struct HXRequest: Sendable, Hashable {
    /// Whether htmx sent the request (`HX-Request`).
    public var isRequest: Bool
    /// Whether the request comes from an element with `hx-boost` (`HX-Boosted`).
    public var isBoosted: Bool
    /// Whether htmx is restoring a page from history after a cache miss (`HX-History-Restore-Request`).
    public var isHistoryRestore: Bool
    /// The browser's current URL (`HX-Current-URL`).
    public var currentURL: String?
    /// The `id` of the target element (`HX-Target`).
    public var target: String?
    /// The `id` of the element that triggered the request (`HX-Trigger`).
    public var trigger: String?
    /// The `name` of the element that triggered the request (`HX-Trigger-Name`).
    public var triggerName: String?
    /// The user's answer to `hx-prompt` (`HX-Prompt`).
    public var prompt: String?

    /// Reads the htmx headers with `header`, which returns a header's value by name.
    public init(header: (String) -> String?) {
        isRequest = header("HX-Request") == "true"
        isBoosted = header("HX-Boosted") == "true"
        isHistoryRestore = header("HX-History-Restore-Request") == "true"
        currentURL = header("HX-Current-URL")
        target = header("HX-Target")
        trigger = header("HX-Trigger")
        triggerName = header("HX-Trigger-Name")
        prompt = header("HX-Prompt")
    }
}

/// The htmx headers of a response, which tell htmx what to do after the request.
///
/// ```swift
/// HTMLResponse(htmx: HXResponse().trigger("todo-added").reswap(.outerHTML)) {
///     TodoRow(todo)
/// }
/// ```
public struct HXResponse: Sendable, Hashable {
    /// The headers to send, in order.
    public private(set) var headers: [Header] = []

    /// One response header.
    public struct Header: Sendable, Hashable {
        public var name: String
        public var value: String
    }

    /// Creates a response with no htmx headers.
    public init() {}

    /// Sends the browser to `url` with a full page load (`HX-Redirect`).
    public func redirect(_ url: String) -> HXResponse { setting("HX-Redirect", url) }
    /// Loads `url` with htmx, without a full page load (`HX-Location`).
    public func location(_ url: String) -> HXResponse { setting("HX-Location", url) }
    /// Reloads the whole page (`HX-Refresh`).
    public func refresh() -> HXResponse { setting("HX-Refresh", "true") }
    /// Pushes `url` into the browser history (`HX-Push-Url`).
    public func pushURL(_ url: String) -> HXResponse { setting("HX-Push-Url", url) }
    /// Replaces the current URL in the browser history (`HX-Replace-Url`).
    public func replaceURL(_ url: String) -> HXResponse { setting("HX-Replace-Url", url) }
    /// Changes how the response is swapped (`HX-Reswap`).
    public func reswap(_ swap: HXSwap) -> HXResponse { setting("HX-Reswap", swap.description) }
    /// Changes the element the response goes into (`HX-Retarget`).
    public func retarget(_ target: HXTarget) -> HXResponse {
        setting("HX-Retarget", target.description)
    }
    /// Takes only the part of the response that matches `selector` (`HX-Reselect`).
    public func reselect(_ selector: String) -> HXResponse { setting("HX-Reselect", selector) }

    /// Fires client-side events as soon as the response arrives (`HX-Trigger`).
    public func trigger(_ events: String...) -> HXResponse {
        setting("HX-Trigger", events.joined(separator: ", "))
    }
    /// Fires client-side events with details, given as JSON values (`HX-Trigger`).
    public func trigger(json events: [String: String]) -> HXResponse {
        setting("HX-Trigger", jsonObject(events))
    }
    /// Fires client-side events after the swap (`HX-Trigger-After-Swap`).
    public func triggerAfterSwap(_ events: String...) -> HXResponse {
        setting("HX-Trigger-After-Swap", events.joined(separator: ", "))
    }
    /// Fires client-side events after the settle step (`HX-Trigger-After-Settle`).
    public func triggerAfterSettle(_ events: String...) -> HXResponse {
        setting("HX-Trigger-After-Settle", events.joined(separator: ", "))
    }

    private func setting(_ name: String, _ value: String) -> HXResponse {
        var copy = self
        copy.headers.removeAll { $0.name == name }
        copy.headers.append(Header(name: name, value: value))
        return copy
    }
}
