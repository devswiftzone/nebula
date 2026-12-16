// State that lives in the browser, for the small interactions that need no round
// trip: a menu that opens, a tab that is chosen. It is Alpine.js underneath, but
// the names and values are checked and quoted here instead of written as scripts.

/// A value a client state can hold: `Bool`, `Int`, `Double` or `String`.
public protocol ClientValue: Sendable {
    /// The value as a JavaScript literal.
    var javaScriptLiteral: String { get }
}

extension Bool: ClientValue {
    public var javaScriptLiteral: String { self ? "true" : "false" }
}

extension Int: ClientValue {
    public var javaScriptLiteral: String { String(self) }
}

extension Double: ClientValue {
    public var javaScriptLiteral: String { isFinite ? format(self) : "null" }
}

extension String: ClientValue {
    public var javaScriptLiteral: String {
        var literal = "'"
        for scalar in unicodeScalars {
            switch scalar {
            case "\\": literal += "\\\\"
            case "'": literal += "\\'"
            case "\n": literal += "\\n"
            case "\r": literal += "\\r"
            case "\u{2028}": literal += "\\u2028"
            case "\u{2029}": literal += "\\u2029"
            default: literal.unicodeScalars.append(scalar)
            }
        }
        return literal + "'"
    }
}

/// A condition on client state, for `visible(when:)` and `style(when: .state(_:))`.
///
/// ```swift
/// .visible(when: "open")                    // open is true
/// .visible(when: .not("open"))
/// .visible(when: .equals("tab", "billing"))
/// ```
public struct ClientCondition: Sendable, Hashable, ExpressibleByStringLiteral {
    /// The condition as a JavaScript expression.
    public let expression: String

    /// A condition written as a JavaScript expression, for what the others cannot say.
    public static func expression(_ expression: String) -> ClientCondition {
        ClientCondition(raw: expression)
    }

    private init(raw: String) {
        expression = raw
    }

    /// The state `name` is true.
    public init(stringLiteral name: String) {
        expression = clientName(name)
    }

    /// The state `name` is true.
    public static func isTrue(_ name: String) -> ClientCondition {
        ClientCondition(stringLiteral: name)
    }

    /// The state `name` equals `value`.
    public static func equals(_ name: String, _ value: some ClientValue) -> ClientCondition {
        ClientCondition(raw: "\(clientName(name)) === \(value.javaScriptLiteral)")
    }

    /// The condition is false.
    public static func not(_ condition: ClientCondition) -> ClientCondition {
        ClientCondition(raw: "!(\(condition.expression))")
    }

    /// Both conditions are true.
    public func and(_ other: ClientCondition) -> ClientCondition {
        ClientCondition(raw: "(\(expression)) && (\(other.expression))")
    }

    /// Either condition is true.
    public func or(_ other: ClientCondition) -> ClientCondition {
        ClientCondition(raw: "(\(expression)) || (\(other.expression))")
    }
}

/// Checks that `name` is a JavaScript identifier, so it cannot be a script.
func clientName(_ name: String) -> String {
    let isIdentifier =
        !name.isEmpty
        && name.unicodeScalars.allSatisfy { $0.isASCIIIdentifierCharacter }
        && !(name.unicodeScalars.first?.isASCIIDigit ?? true)
    precondition(
        isIdentifier, "A client state's name must be letters, digits, _ or $, not starting with a digit: \(name)")
    return name
}

extension Unicode.Scalar {
    fileprivate var isASCIIDigit: Bool { ("0"..."9").contains(self) }
    fileprivate var isASCIIIdentifierCharacter: Bool {
        isASCIIDigit || ("a"..."z").contains(self) || ("A"..."Z").contains(self) || self == "_" || self == "$"
    }
}

extension StyleCondition {
    /// Client state holds, such as `.state("open")` or `.state(.equals("tab", "billing"))`.
    ///
    /// The view gets the style's class while the condition is true, through Alpine.js.
    public static func state(_ condition: ClientCondition) -> StyleCondition {
        StyleCondition(client: condition.expression)
    }
}

extension AttributedHTML {
    /// Declares client state `name`, starting at `initial`, for the view and what it holds.
    ///
    /// ```swift
    /// VStack {
    ///     Button("Details").toggles("open")
    ///     P("More about it.").visible(when: "open").transition(.opacity)
    /// }
    /// .clientState("open", false)
    /// ```
    ///
    /// Several states on one view share one Alpine scope, as does an `x-data` the
    /// view already has. It needs Alpine.js, which `NebulaScripts` loads.
    public func clientState(_ name: String, _ initial: some ClientValue) -> Self {
        merging(entry: "\(clientName(name)): \(initial.javaScriptLiteral)", intoObject: "x-data")
    }

    /// Flips the client state `name` when `event` happens, a click by default.
    public func toggles(_ name: String, on event: String = "click") -> Self {
        let name = clientName(name)
        return appending(statement: "\(name) = !\(name)", to: "x-on:" + event)
    }

    /// Sets the client state `name` to `value` when `event` happens, a click by default.
    public func sets(_ name: String, to value: some ClientValue, on event: String = "click") -> Self {
        appending(statement: "\(clientName(name)) = \(value.javaScriptLiteral)", to: "x-on:" + event)
    }

    /// Shows the view only while `condition` holds. Until Alpine.js starts, the
    /// view is hidden.
    public func visible(when condition: ClientCondition) -> Self {
        attribute("x-show", condition.expression).attribute("x-cloak")
    }

    /// Adds `entry` to an attribute that holds a JavaScript object, such as `x-data`.
    func merging(entry: String, intoObject name: String) -> Self {
        let value: String
        switch attributes[name] {
        case let current?? where !trimmed(current).isEmpty:
            let current = trimmed(current)
            if current.hasPrefix("{") && current.hasSuffix("}") {
                let inner = trimmed(String(current.dropFirst().dropLast()))
                value = inner.isEmpty ? "{ \(entry) }" : "{ \(inner), \(entry) }"
            } else {
                value = "{ ...(\(current)), \(entry) }"
            }
        default:
            value = "{ \(entry) }"
        }
        return attribute(name, value)
    }

    /// Adds `statement` to an event handler, after what it already does.
    func appending(statement: String, to name: String) -> Self {
        switch attributes[name] {
        case let current?? where !trimmed(current).isEmpty: attribute(name, current + "; " + statement)
        default: attribute(name, statement)
        }
    }
}

extension HTML {
    /// Declares client state `name`, starting at `initial`, for what the view holds.
    ///
    /// The HTML is wrapped in a `<div>` with `display: contents`, which changes no layout.
    public func clientState(_ name: String, _ initial: some ClientValue) -> Div<Self> {
        Div { self }.uiStyle(UIStyle().setting("display", "contents")).clientState(name, initial)
    }

    /// Shows the view only while `condition` holds.
    ///
    /// The HTML is wrapped in a `<div>` that is shown and hidden.
    public func visible(when condition: ClientCondition) -> Div<Self> {
        Div { self }.visible(when: condition)
    }
}

private func trimmed(_ text: String) -> String {
    String(text.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
}
