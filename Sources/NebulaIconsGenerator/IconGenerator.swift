// The work of `swift package nebula-icons`, without the network or the file
// system, so it can be tested: find the icons code uses, turn a Swift name into
// Lucide's, check an icon's SVG, and write the generated file.

/// Finds the icons code uses and writes the Swift file that defines them.
public enum IconGenerator {
    /// The Lucide version used when none is given.
    public static let defaultLucideVersion = "1.93.0"

    /// The name of the generated file in each target.
    public static let fileName = "NebulaIcons.generated.swift"

    /// An icon in the generated file.
    public struct GeneratedIcon: Sendable, Equatable {
        /// The Swift name, such as `trash2`.
        public var swiftName: String
        /// Lucide's name, such as `trash-2`.
        public var lucideName: String
        /// The shapes inside the `<svg>` element.
        public var markup: String

        public init(swiftName: String, lucideName: String, markup: String) {
            self.swiftName = swiftName
            self.lucideName = lucideName
            self.markup = markup
        }
    }

    /// A generated file, read back.
    public struct GeneratedFile: Sendable, Equatable {
        public var lucideVersion: String
        public var license: String
        public var icons: [GeneratedIcon]
    }

    /// An error in an icon's SVG.
    public struct InvalidSVG: Error, Equatable, CustomStringConvertible {
        public let reason: String
        public var description: String { reason }
    }

    // MARK: Finding the icons code uses

    private static let identifier = #"`?([A-Za-z_][A-Za-z0-9_]*)`?"#
    private static let usagePatterns = [
        #"\bIcon\(\s*\."# + identifier,
        #"\bicon:\s*\."# + identifier,
        #"\bIcon\.Name\."# + identifier,
        #"\bIcon\.Name\??\s*=\s*\."# + identifier,
    ]
    private static let notIcons: Set<String> = ["init", "id"]

    /// The Swift names of the icons `source` uses: `Icon(.name)`,
    /// `IconLabel("…", icon: .name)`, `Icon.Name.name`, `let x: Icon.Name = .name`,
    /// `let x: [Icon.Name] = [.a, .b]`, and the names in a
    /// `// nebula-icons: a, b` comment.
    public static func iconNames(in source: String) -> Set<String> {
        var names = Set<String>()
        for pattern in usagePatterns {
            guard let regex = try? Regex(pattern) else { continue }
            for match in source.matches(of: regex) {
                if let name = match.output[1].substring {
                    names.insert(String(name))
                }
            }
        }
        if let arrays = try? Regex(#"\[Icon\.Name\]\s*=\s*\[([^\]]*)\]"#),
            let member = try? Regex(#"\."# + identifier)
        {
            for match in source.matches(of: arrays) {
                guard let list = match.output[1].substring else { continue }
                for item in list.matches(of: member) {
                    if let name = item.output[1].substring {
                        names.insert(String(name))
                    }
                }
            }
        }
        if let directive = try? Regex(#"//\s*nebula-icons:([^\n]*)"#) {
            for match in source.matches(of: directive) {
                guard let list = match.output[1].substring else { continue }
                for name in list.split(whereSeparator: { $0 == "," || $0 == " " }) where !name.isEmpty {
                    names.insert(String(name))
                }
            }
        }
        return names.subtracting(notIcons)
    }

    // MARK: Names

    /// Lucide's names that `swiftName` can stand for, most likely first:
    /// `trash2` is `trash-2`, `arrowDown01` is `arrow-down-0-1`, and `grid2x2` is
    /// `grid-2x2`. A capital always starts a new word; where letters meet digits,
    /// or digits meet digits, there may or may not be a hyphen.
    public static func lucideCandidates(for swiftName: String) -> [String] {
        // Words, split before capitals.
        var words: [String] = []
        for character in swiftName {
            if character.isUppercase || words.isEmpty {
                words.append(String(character).lowercased())
            } else {
                words[words.count - 1].append(character)
            }
        }
        var candidates = [""]
        for word in words {
            let variants = hyphenations(of: word)
            candidates = candidates.flatMap { prefix in
                variants.map { prefix.isEmpty ? $0 : prefix + "-" + $0 }
            }
            candidates = Array(candidates.prefix(64))
        }
        // More hyphens first: Lucide puts digits in words of their own most often.
        return candidates.enumerated()
            .sorted { lhs, rhs in
                let left = lhs.element.count(where: { $0 == "-" })
                let right = rhs.element.count(where: { $0 == "-" })
                return left != right ? left > right : lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    /// The ways to put hyphens where letters meet digits or digits meet digits in `word`.
    private static func hyphenations(of word: String) -> [String] {
        var results = [""]
        var previous: Character?
        for character in word {
            let isBoundary = previous.map { $0.isNumber || character.isNumber } ?? false
            results = results.flatMap { prefix in
                isBoundary
                    ? [prefix + "-" + String(character), prefix + String(character)] : [prefix + String(character)]
            }
            previous = character
        }
        return results
    }

    /// The Swift name for Lucide's `name`: `arrow-up-right` is `arrowUpRight`.
    public static func swiftName(forLucideName name: String) -> String {
        let words = name.split(separator: "-")
        guard let first = words.first else { return name }
        return String(first) + words.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
    }

    // MARK: Checking an icon

    private static let shapes: Set<String> = ["path", "circle", "rect", "line", "polyline", "polygon", "ellipse"]
    private static let attributes: Set<String> = [
        "d", "cx", "cy", "r", "rx", "ry", "x", "y", "x1", "y1", "x2", "y2", "width", "height", "points", "transform",
    ]

    /// The shapes inside a Lucide SVG file, written again from what was read, so
    /// they hold only drawing: shapes and their geometry, nothing that runs or loads.
    public static func markup(fromSVG svg: String) throws(InvalidSVG) -> String {
        var text = svg
        while let start = text.firstRange(of: "<!--"), let end = text[start.upperBound...].firstRange(of: "-->") {
            text.removeSubrange(start.lowerBound..<end.upperBound)
        }
        guard let open = text.firstRange(of: "<svg"),
            let openEnd = text[open.upperBound...].firstIndex(of: ">"),
            let close = text.firstRange(of: "</svg>")
        else { throw InvalidSVG(reason: "it is not an SVG file") }
        guard text[open.upperBound..<openEnd].contains(#"viewBox="0 0 24 24""#) else {
            throw InvalidSVG(reason: "it is not 24 by 24")
        }
        var body = text[text.index(after: openEnd)..<close.lowerBound]
        guard let element = try? Regex(#"^\s*<([a-z]+)((?:\s+[a-z0-9-]+="[^"<>&]*")*)\s*/>"#),
            let attribute = try? Regex(#"([a-z0-9-]+)="([^"]*)""#)
        else { throw InvalidSVG(reason: "internal error") }

        var parts: [String] = []
        while let match = body.firstMatch(of: element) {
            let tag = String(match.output[1].substring ?? "")
            guard shapes.contains(tag) else { throw InvalidSVG(reason: "it has a <\(tag)> element") }
            var written: [String] = []
            for pair in (match.output[2].substring ?? "").matches(of: attribute) {
                let name = String(pair.output[1].substring ?? "")
                guard attributes.contains(name) else { throw InvalidSVG(reason: "it has a \(name) attribute") }
                written.append("\(name)=\"\(pair.output[2].substring ?? "")\"")
            }
            parts.append("<\(tag) \(written.joined(separator: " "))/>")
            body = body[match.range.upperBound...]
        }
        guard body.allSatisfy(\.isWhitespace) else { throw InvalidSVG(reason: "it has content that is not a shape") }
        guard !parts.isEmpty else { throw InvalidSVG(reason: "it draws nothing") }
        return parts.joined()
    }

    // MARK: The generated file

    /// The generated file for `icons`, sorted by name.
    public static func file(icons: [GeneratedIcon], lucideVersion: String, license: String) -> String {
        var lines = [
            "// swift-format-ignore-file",
            "// Generated by `swift package nebula-icons`. Do not edit it by hand: use icons in",
            "// your code and run the command again, and it adds and removes them here.",
            "//",
            "// Lucide \(lucideVersion), https://lucide.dev. Its license:",
            "//",
        ]
        for line in license.split(separator: "\n", omittingEmptySubsequences: false) {
            lines.append(line.isEmpty ? "// |" : "// | " + line)
        }
        lines += ["", "import NebulaIcons", "", "extension Icon.Name {"]
        for icon in icons.sorted(by: { $0.swiftName < $1.swiftName }) {
            var hashes = "#"
            while icon.markup.contains("\"" + hashes) { hashes += "#" }
            let name = keywords.contains(icon.swiftName) ? "`\(icon.swiftName)`" : icon.swiftName
            lines.append("    /// Lucide's `\(icon.lucideName)` icon.")
            lines.append(
                "    static let \(name) = Icon.Name(\"\(icon.lucideName)\", svg: \(hashes)\"\(icon.markup)\"\(hashes))"
            )
        }
        lines.append("}")
        return lines.joined(separator: "\n") + "\n"
    }

    /// Reads back a file that ``file(icons:lucideVersion:license:)`` wrote, or
    /// returns `nil` for anything else.
    public static func parse(_ text: String) -> GeneratedFile? {
        guard let versionRegex = try? Regex(#"// Lucide (\S+), https://lucide\.dev"#),
            let version = text.firstMatch(of: versionRegex)?.output[1].substring,
            let iconRegex = try? Regex(
                #"static let `?([A-Za-z_][A-Za-z0-9_]*)`? = Icon\.Name\("([a-z0-9-]+)", svg: (#+)"(.*)"\3\)"#
            )
        else { return nil }
        var license: [String] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if line == "// |" {
                license.append("")
            } else if line.hasPrefix("// | ") {
                license.append(String(line.dropFirst(5)))
            }
        }
        let icons = text.matches(of: iconRegex).compactMap { match -> GeneratedIcon? in
            guard let swift = match.output[1].substring, let lucide = match.output[2].substring,
                let markup = match.output[4].substring
            else { return nil }
            return GeneratedIcon(swiftName: String(swift), lucideName: String(lucide), markup: String(markup))
        }
        return GeneratedFile(lucideVersion: String(version), license: license.joined(separator: "\n"), icons: icons)
    }

    private static let keywords: Set<String> = [
        "associatedtype", "class", "deinit", "enum", "extension", "fileprivate", "func", "import", "init", "inout",
        "internal", "let", "open", "operator", "private", "protocol", "public", "rethrows", "static", "struct",
        "subscript", "typealias", "var", "break", "case", "catch", "continue", "default", "defer", "do", "else",
        "fallthrough", "for", "guard", "if", "in", "repeat", "return", "throw", "switch", "where", "while", "as",
        "false", "is", "nil", "self", "super", "throws", "true", "try", "await", "any", "some",
    ]
}
