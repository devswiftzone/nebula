import NebulaIconsGenerator
import Testing

@Suite struct IconGeneratorTests {
    @Test func findsUsedIcons() {
        let source = """
            Icon(.settings)
            Icon( .trash2, label: "Delete").size(20)
            IconLabel("Home", icon: .house)
            let a = Icon.Name.arrowUpRight
            let b: Icon.Name = .heart
            let c: Icon.Name? = .star
            let d: [Icon.Name] = [.sun, .moon]
            Icon(.`repeat`)
            // nebula-icons: bell, circle-check
            Icon.Name.init("x", svg: "")
            """
        #expect(
            IconGenerator.iconNames(in: source)
                == [
                    "settings", "trash2", "house", "arrowUpRight", "heart", "star", "sun", "moon", "repeat", "bell",
                    "circle-check",
                ]
        )
        #expect(IconGenerator.iconNames(in: "Text(.init()); Button(.plain)").isEmpty)
    }

    @Test func lucideNames() {
        #expect(IconGenerator.lucideCandidates(for: "settings") == ["settings"])
        #expect(IconGenerator.lucideCandidates(for: "arrowUpRight") == ["arrow-up-right"])
        #expect(IconGenerator.lucideCandidates(for: "trash2") == ["trash-2", "trash2"])
        #expect(IconGenerator.lucideCandidates(for: "arrowDown01").first == "arrow-down-0-1")
        #expect(IconGenerator.lucideCandidates(for: "grid2x2").contains("grid-2x2"))
        #expect(IconGenerator.swiftName(forLucideName: "arrow-up-right") == "arrowUpRight")
        #expect(IconGenerator.swiftName(forLucideName: "trash-2") == "trash2")
    }

    @Test func checksSVG() throws {
        let svg = """
            <!-- @license lucide-static v1.92.0 - ISC -->
            <svg class="lucide" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"
              fill="none" stroke="currentColor">
              <path d="M9 4a2 2 0 0 1 4 0" />
              <circle cx="12" cy="12" r="3" />
            </svg>
            """
        #expect(
            try IconGenerator.markup(fromSVG: svg) == #"<path d="M9 4a2 2 0 0 1 4 0"/><circle cx="12" cy="12" r="3"/>"#)

        func rejects(_ body: String) {
            #expect(throws: IconGenerator.InvalidSVG.self) {
                try IconGenerator.markup(fromSVG: #"<svg viewBox="0 0 24 24">"# + body + "</svg>")
            }
        }
        rejects(#"<script>alert(1)</script>"#)
        rejects(#"<path d="M0" onload="alert(1)"/>"#)
        rejects(#"<image href="x.png"/>"#)
        rejects(#"<path d="M0"/><foreignObject/>"#)
        rejects("")
        #expect(throws: IconGenerator.InvalidSVG.self) { try IconGenerator.markup(fromSVG: "<p>no</p>") }
        #expect(throws: IconGenerator.InvalidSVG.self) {
            try IconGenerator.markup(fromSVG: #"<svg viewBox="0 0 16 16"><path d="M0"/></svg>"#)
        }
    }

    @Test func writesAndReadsTheFile() {
        let icons = [
            IconGenerator.GeneratedIcon(swiftName: "trash2", lucideName: "trash-2", markup: #"<path d="M3 6h18"/>"#),
            IconGenerator.GeneratedIcon(swiftName: "repeat", lucideName: "repeat", markup: #"<path d="M0"/>"#),
        ]
        let license = "ISC License\n\nCopyright (c) Lucide"
        let file = IconGenerator.file(icons: icons, lucideVersion: "1.93.0", license: license)
        #expect(file.hasPrefix("// swift-format-ignore-file\n"))
        #expect(file.contains("// | ISC License\n// |\n// | Copyright (c) Lucide\n"))
        #expect(
            file.contains(
                "import NebulaIcons\n\nextension Icon.Name {\n    /// Lucide's `repeat` icon.\n    static let `repeat`")
        )
        #expect(file.contains(##"static let trash2 = Icon.Name("trash-2", svg: #"<path d="M3 6h18"/>"#)"##))

        let parsed = IconGenerator.parse(file)
        #expect(parsed?.lucideVersion == "1.93.0")
        #expect(parsed?.license == license)
        #expect(parsed?.icons == icons.sorted { $0.swiftName < $1.swiftName })
        #expect(IconGenerator.parse("struct Foo {}") == nil)
    }
}
