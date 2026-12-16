/// Collects the UTF-8 bytes of rendered HTML.
///
/// You only use the renderer directly when you write a ``PrimitiveHTML``.
public struct HTMLRenderer: Sendable {
    /// The bytes written so far.
    public private(set) var bytes: [UInt8]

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

    /// Writes ` name="value"`, or ` name` for an attribute without a value.
    public mutating func write(_ attribute: HTMLAttribute) {
        bytes.append(UInt8(ascii: " "))
        write(raw: attribute.name)
        if let value = attribute.value {
            write(raw: "=\"")
            write(escaped: value)
            bytes.append(UInt8(ascii: "\""))
        }
    }
}
