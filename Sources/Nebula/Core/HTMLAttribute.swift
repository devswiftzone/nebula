/// An attribute of an HTML element.
public struct HTMLAttribute: Sendable, Hashable {
    /// The attribute's name, such as `class` or `hx-get`.
    public var name: String
    /// The attribute's value, or `nil` for a boolean attribute such as `disabled`.
    public var value: String?

    /// Creates an attribute. Leave `value` out for a boolean attribute.
    public init(_ name: String, _ value: String? = nil) {
        self.name = name
        self.value = value
    }
}

/// The attributes of an element, in the order they were first set.
///
/// Setting an attribute that is already there replaces its value, except for
/// `class`, whose values are joined with a space, and `style`, whose values are
/// joined with `; `. So `.class("a").class("b")` gives `class="a b"`.
public struct HTMLAttributes: Sendable, Hashable, Sequence {
    private var storage: [HTMLAttribute] = []

    /// Creates an empty set of attributes.
    public init() {}

    /// Creates a set of attributes, merging repeated names.
    public init(_ attributes: [HTMLAttribute]) {
        for attribute in attributes {
            set(attribute)
        }
    }

    public func makeIterator() -> IndexingIterator<[HTMLAttribute]> {
        storage.makeIterator()
    }

    /// Whether there are no attributes.
    public var isEmpty: Bool { storage.isEmpty }

    /// The value of the attribute named `name`: `.some(nil)` for a boolean
    /// attribute, `nil` if there is no such attribute.
    public subscript(name: String) -> String?? {
        storage.first { $0.name == name }.map(\.value)
    }

    /// Sets an attribute, merging `class` and `style` with any value already set.
    public mutating func set(_ attribute: HTMLAttribute) {
        guard let index = storage.firstIndex(where: { $0.name == attribute.name }) else {
            storage.append(attribute)
            return
        }
        switch (attribute.name, storage[index].value, attribute.value) {
        case ("class", let old?, let new?) where !old.isEmpty && !new.isEmpty:
            storage[index].value = old + " " + new
        case ("style", let old?, let new?) where !old.isEmpty && !new.isEmpty:
            storage[index].value = old + "; " + new
        default:
            storage[index] = attribute
        }
    }

    /// Removes the attribute named `name`, if there is one.
    public mutating func remove(_ name: String) {
        storage.removeAll { $0.name == name }
    }
}

// MARK: Style rules

extension HTMLAttribute {
    /// The start of the names of attributes that carry CSS rules instead of markup.
    static let styleRulePrefix = "\u{1}nebula-style-rule:"

    /// An attribute that is not written, but adds `rule` to the page's CSS when
    /// its element is rendered. See ``HTMLRenderer/addStyleRule(_:)``.
    ///
    /// Set it on an element with the class the rule selects, so the element and
    /// its rule travel together, in a page or in a fragment. `key` tells rules apart:
    /// an element keeps one rule for each key.
    public static func styleRule(_ key: String, _ rule: String) -> HTMLAttribute {
        HTMLAttribute(styleRulePrefix + key, rule)
    }

    /// A class name made from `css`, such as `n-3f9a2c1b`: the same text gives the
    /// same name in every page and fragment, so a rule written twice is harmless.
    public static func generatedClassName(for css: String) -> String {
        // 32-bit FNV-1a.
        var hash: UInt32 = 0x811c_9dc5
        for byte in css.utf8 {
            hash = (hash ^ UInt32(byte)) &* 0x0100_0193
        }
        let hex = String(hash, radix: 16)
        return "n-" + String(repeating: "0", count: 8 - hex.count) + hex
    }
}
