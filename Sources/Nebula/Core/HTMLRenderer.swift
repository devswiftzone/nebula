/// Collects the UTF-8 bytes of rendered HTML.
///
/// You only use the renderer directly when you write a ``PrimitiveHTML``.
public struct HTMLRenderer: Sendable {
    /// The bytes written so far.
    public private(set) var bytes: [UInt8]

    /// The CSS rules collected so far, in the order they were first added.
    public private(set) var styleRules: [String] = []
    private var seenStyleRules: Set<String> = []

    /// Creates a renderer that appends to `bytes`.
    public init(bytes: [UInt8] = []) {
        self.bytes = bytes
        self.bytes.reserveCapacity(bytes.count + 1024)
    }

    /// The bytes written so far, decoded as a string.
    public var string: String {
        String(decoding: bytes, as: UTF8.self)
    }

    /// Writes `markup` as it is, without escaping it.
    public mutating func write(raw markup: String) {
        bytes.append(contentsOf: markup.utf8)
    }

    /// Writes `text`, escaping the characters that have a meaning in HTML:
    /// `&`, `<`, `>`, `"` and `'`.
    public mutating func write(escaped text: String) {
        for byte in text.utf8 {
            switch byte {
            case UInt8(ascii: "&"): bytes.append(contentsOf: "&amp;".utf8)
            case UInt8(ascii: "<"): bytes.append(contentsOf: "&lt;".utf8)
            case UInt8(ascii: ">"): bytes.append(contentsOf: "&gt;".utf8)
            case UInt8(ascii: "\""): bytes.append(contentsOf: "&quot;".utf8)
            case UInt8(ascii: "'"): bytes.append(contentsOf: "&#39;".utf8)
            default: bytes.append(byte)
            }
        }
    }

    /// Adds a CSS rule for the page, such as `.n-1a2b:hover{color:red !important}`.
    ///
    /// When rendering ends, the rules go into the `<style>` element of the
    /// ``Document``, or into one placed before a fragment. A rule added twice is
    /// written once. Characters that could end the `<style>` element are escaped.
    public mutating func addStyleRule(_ rule: String) {
        let rule = cssEscaped(rule)
        if seenStyleRules.insert(rule).inserted {
            styleRules.append(rule)
        }
    }

    /// Writes ` name="value"`, or ` name` for an attribute without a value.
    ///
    /// An attribute made by ``HTMLAttribute/styleRule(_:_:)`` is not written: its
    /// rule is added with ``addStyleRule(_:)``.
    public mutating func write(_ attribute: HTMLAttribute) {
        if attribute.name.hasPrefix(HTMLAttribute.styleRulePrefix) {
            if let rule = attribute.value { addStyleRule(rule) }
            return
        }
        bytes.append(UInt8(ascii: " "))
        write(raw: attribute.name)
        if let value = attribute.value {
            write(raw: "=\"")
            write(escaped: value)
            bytes.append(UInt8(ascii: "\""))
        }
    }
}

// MARK: Style rules

extension HTMLRenderer {
    /// The comment ``Document`` writes at the end of `<head>`, where the rules go.
    static let styleMarker = "<!--nebula:styles-->"

    /// Puts the collected rules into the markup written since `start`: in place of
    /// the marker of a document, or before a fragment. Without rules, it removes the marker.
    mutating func finishStyles(from start: Int) {
        let marker = Array(Self.styleMarker.utf8)
        let markerIndex = bytes[start...].firstRange(of: marker)
        let css = styleRules.joined(separator: "\n")
        if let markerIndex {
            let replacement = styleRules.isEmpty ? "" : #"<style id="nebula-styles">"# + css + "</style>"
            bytes.replaceSubrange(markerIndex, with: Array(replacement.utf8))
        } else if !styleRules.isEmpty {
            bytes.insert(contentsOf: Array((#"<style data-nebula-styles>"# + css + "</style>").utf8), at: start)
        }
    }
}

/// Escapes `<` in CSS, so a rule cannot end its `<style>` element, and removes line breaks.
private func cssEscaped(_ rule: String) -> String {
    guard rule.contains(where: { $0 == "<" || $0 == "\n" || $0 == "\r" }) else { return rule }
    var escaped = ""
    for character in rule {
        switch character {
        case "<": escaped += "\\3c "
        case "\n", "\r", "\r\n": escaped += " "
        default: escaped.append(character)
        }
    }
    return escaped
}
