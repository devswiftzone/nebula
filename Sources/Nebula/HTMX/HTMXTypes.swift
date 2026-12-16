/// How htmx puts a response into the page: the value of `hx-swap` and `HX-Reswap`.
///
/// ```swift
/// Button("Load more")
///     .hxGet("/items?page=2")
///     .hxSwap(.beforeEnd.settle(.milliseconds(200)).scroll(.bottom))
/// ```
public struct HXSwap: Sendable, Hashable, ExpressibleByStringLiteral, CustomStringConvertible {
    public var description: String

    /// Creates a swap from a raw `hx-swap` value, such as `"outerHTML swap:1s"`.
    public init(_ value: String) { description = value }

    public init(stringLiteral value: String) { description = value }

    /// Replaces the target's content. This is htmx's default.
    public static let innerHTML = HXSwap("innerHTML")
    /// Replaces the whole target element.
    public static let outerHTML = HXSwap("outerHTML")
    /// Replaces the target's text, without parsing the response as HTML.
    public static let textContent = HXSwap("textContent")
    /// Inserts before the target element.
    public static let beforeBegin = HXSwap("beforebegin")
    /// Inserts before the target's first child.
    public static let afterBegin = HXSwap("afterbegin")
    /// Inserts after the target's last child.
    public static let beforeEnd = HXSwap("beforeend")
    /// Inserts after the target element.
    public static let afterEnd = HXSwap("afterend")
    /// Deletes the target, whatever the response.
    public static let delete = HXSwap("delete")
    /// Changes nothing in the target. Out-of-band swaps still happen.
    public static let none = HXSwap("none")

    /// Where to scroll or show: the top or bottom of the element.
    public enum Edge: String, Sendable {
        case top, bottom
    }

    /// Waits before swapping the content.
    public func swap(_ delay: Duration) -> HXSwap { adding("swap", Self.time(delay)) }
    /// Waits between the swap and the settle step, when CSS transitions run.
    public func settle(_ delay: Duration) -> HXSwap { adding("settle", Self.time(delay)) }
    /// Scrolls the target after the swap.
    public func scroll(_ edge: Edge, of selector: String? = nil) -> HXSwap {
        adding("scroll", selector.map { "\($0):\(edge.rawValue)" } ?? edge.rawValue)
    }
    /// Scrolls the page so the target is visible after the swap.
    public func show(_ edge: Edge, of selector: String? = nil) -> HXSwap {
        adding("show", selector.map { "\($0):\(edge.rawValue)" } ?? edge.rawValue)
    }
    /// Uses the View Transitions API for the swap.
    public func transition(_ isOn: Bool = true) -> HXSwap { adding("transition", String(isOn)) }
    /// Whether to scroll to a focused element after the swap.
    public func focusScroll(_ isOn: Bool) -> HXSwap { adding("focus-scroll", String(isOn)) }

    private func adding(_ name: String, _ value: String) -> HXSwap {
        HXSwap(description + " " + name + ":" + value)
    }

    static func time(_ duration: Duration) -> String {
        let (seconds, attoseconds) = duration.components
        return String(seconds * 1000 + attoseconds / 1_000_000_000_000_000) + "ms"
    }
}

/// The element htmx puts a response into: the value of `hx-target` and `HX-Retarget`.
///
/// Write a CSS selector as a string, or use one of htmx's relative targets:
/// `.hxTarget("#results")`, `.hxTarget(.closest("tr"))`.
public struct HXTarget: Sendable, Hashable, ExpressibleByStringLiteral, CustomStringConvertible {
    public var description: String

    /// Creates a target from a CSS selector or a raw `hx-target` value.
    public init(_ value: String) { description = value }

    public init(stringLiteral value: String) { description = value }

    /// The element that made the request.
    public static let this = HXTarget("this")
    /// The closest ancestor, or the element itself, that matches `selector`.
    public static func closest(_ selector: String) -> HXTarget { HXTarget("closest " + selector) }
    /// The first descendant that matches `selector`.
    public static func find(_ selector: String) -> HXTarget { HXTarget("find " + selector) }
    /// The next sibling, or the next element in the page that matches `selector`.
    public static func next(_ selector: String? = nil) -> HXTarget {
        HXTarget(selector.map { "next " + $0 } ?? "next")
    }
    /// The previous sibling, or the previous element in the page that matches `selector`.
    public static func previous(_ selector: String? = nil) -> HXTarget {
        HXTarget(selector.map { "previous " + $0 } ?? "previous")
    }
}

/// What makes htmx send a request: one entry of `hx-trigger`.
///
/// ```swift
/// Input().name("q")
///     .hxGet("/search")
///     .hxTrigger(.event("input").changed().delay(.milliseconds(300)), .event("search"))
/// ```
public struct HXTrigger: Sendable, Hashable, ExpressibleByStringLiteral, CustomStringConvertible {
    public var description: String

    /// Creates a trigger from a raw `hx-trigger` value, such as `"keyup changed delay:500ms"`.
    public init(_ value: String) { description = value }

    public init(stringLiteral value: String) { description = value }

    /// A DOM event, such as `click` or `submit`, with an optional JavaScript filter:
    /// `.event("keyup", filter: "key == 'Enter'")`.
    public static func event(_ name: String, filter: String? = nil) -> HXTrigger {
        HXTrigger(filter.map { "\(name)[\($0)]" } ?? name)
    }

    public static let click = HXTrigger("click")
    public static let change = HXTrigger("change")
    public static let submit = HXTrigger("submit")
    /// When the element is loaded into the page.
    public static let load = HXTrigger("load")
    /// When the element first scrolls into view.
    public static let revealed = HXTrigger("revealed")
    /// When the element starts to intersect the viewport.
    public static let intersect = HXTrigger("intersect")

    /// Repeatedly, every `interval`.
    public static func every(_ interval: Duration) -> HXTrigger {
        HXTrigger("every " + HXSwap.time(interval))
    }

    /// Only the first time.
    public func once() -> HXTrigger { adding("once") }
    /// Only when the element's value has changed.
    public func changed() -> HXTrigger { adding("changed") }
    /// Waits until no event has come for `delay`, then sends the request.
    public func delay(_ delay: Duration) -> HXTrigger { adding("delay:" + HXSwap.time(delay)) }
    /// Sends at most one request every `interval`.
    public func throttle(_ interval: Duration) -> HXTrigger {
        adding("throttle:" + HXSwap.time(interval))
    }
    /// Listens for the event on other elements, such as `document` or a CSS selector.
    public func from(_ selector: String) -> HXTrigger { adding("from:" + selector) }
    /// Listens on this element, but only for events whose target matches `selector`.
    public func target(_ selector: String) -> HXTrigger { adding("target:" + selector) }
    /// Stops the event from reaching other listeners.
    public func consume() -> HXTrigger { adding("consume") }
    /// What to do when a request is already in flight: `drop`, `abort`, `replace`, `queue first` and so on.
    public func queue(_ policy: String) -> HXTrigger { adding("queue:" + policy) }

    private func adding(_ modifier: String) -> HXTrigger {
        HXTrigger(description + " " + modifier)
    }
}

/// Builds a JSON object from string values, for `hx-vals` and `hx-headers`.
/// Keys are sorted so the output is stable.
func jsonObject(_ values: [String: String]) -> String {
    var json = "{"
    for (index, key) in values.keys.sorted().enumerated() {
        if index > 0 { json += "," }
        json += jsonString(key) + ":" + jsonString(values[key]!)
    }
    return json + "}"
}

/// Quotes and escapes `value` as a JSON string.
func jsonString(_ value: String) -> String {
    var json = "\""
    for scalar in value.unicodeScalars {
        switch scalar {
        case "\"": json += "\\\""
        case "\\": json += "\\\\"
        case "\n": json += "\\n"
        case "\r": json += "\\r"
        case "\t": json += "\\t"
        case _ where scalar.value < 0x20:
            let hex = String(scalar.value, radix: 16)
            json += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
        default: json.unicodeScalars.append(scalar)
        }
    }
    return json + "\""
}
