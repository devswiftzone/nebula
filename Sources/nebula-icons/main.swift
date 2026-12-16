// The tool behind `swift package nebula-icons`: finds the icons a target's code
// uses, downloads the ones its generated file does not have yet from Lucide, and
// writes the file. The plugin runs it once for each target.
//
// Usage: nebula-icons --output <file> [--lucide-version <version>] [--icon <name>]... <swift-file>...

import Foundation
import NebulaIconsGenerator

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct Failure: Error, CustomStringConvertible {
    let description: String
}

func download(_ url: URL) async throws -> String? {
    let (data, response) = try await URLSession.shared.data(from: url)
    guard let status = (response as? HTTPURLResponse)?.statusCode else { return nil }
    guard status == 200 else {
        if status == 404 { return nil }
        throw Failure(description: "\(url) answered \(status)")
    }
    return String(decoding: data, as: UTF8.self)
}

func run() async throws {
    var arguments = CommandLine.arguments.dropFirst()
    var output: String?
    var requestedVersion: String?
    var extraIcons: [String] = []
    var sources: [String] = []
    while let argument = arguments.popFirst() {
        switch argument {
        case "--output": output = arguments.popFirst()
        case "--lucide-version": requestedVersion = arguments.popFirst()
        case "--icon": arguments.popFirst().map { extraIcons.append($0) }
        default: sources.append(argument)
        }
    }
    guard let output else { throw Failure(description: "usage: nebula-icons --output <file> <swift-file>...") }

    var used = Set(extraIcons)
    for path in sources where !path.hasSuffix(IconGenerator.fileName) {
        used.formUnion(IconGenerator.iconNames(in: try String(contentsOfFile: path, encoding: .utf8)))
    }

    let existing = (try? String(contentsOfFile: output, encoding: .utf8)).flatMap(IconGenerator.parse)
    let version = requestedVersion ?? existing?.lucideVersion ?? IconGenerator.defaultLucideVersion
    let outputName = URL(fileURLWithPath: output).lastPathComponent

    if used.isEmpty {
        if existing != nil {
            try FileManager.default.removeItem(atPath: output)
            print("No icons used: removed \(outputName).")
        } else {
            print("No icons used.")
        }
        return
    }

    // Keep what the file already has, at the same Lucide version.
    var known: [String: IconGenerator.GeneratedIcon] = [:]
    if let existing, existing.lucideVersion == version {
        for icon in existing.icons { known[icon.swiftName] = icon }
    }
    let base = URL(string: "https://unpkg.com/lucide-static@\(version)/")!
    var icons: [IconGenerator.GeneratedIcon] = []
    var downloaded: [String] = []
    var missing: [String] = []
    for name in used.sorted() {
        if let icon = known[name] {
            icons.append(icon)
            continue
        }
        var found = false
        for candidate in IconGenerator.lucideCandidates(for: name) {
            guard let svg = try await download(base.appending(path: "icons/\(candidate).svg")) else { continue }
            do {
                icons.append(
                    .init(swiftName: name, lucideName: candidate, markup: try IconGenerator.markup(fromSVG: svg)))
            } catch {
                throw Failure(description: "Lucide's \(candidate) icon was not used: \(error)")
            }
            downloaded.append(candidate)
            found = true
            break
        }
        if !found { missing.append(name) }
    }
    guard missing.isEmpty else {
        throw Failure(
            description: "Lucide \(version) has no icon for "
                + missing.map { "`\($0)`" }.joined(separator: ", ")
                + ". Find the names at https://lucide.dev/icons, and write them in camel case: arrow-up-right is .arrowUpRight."
        )
    }

    let license: String
    if let existing, existing.lucideVersion == version, !existing.license.isEmpty {
        license = existing.license
    } else if let text = try await download(base.appending(path: "LICENSE")) {
        license = text.trimmingCharacters(in: .whitespacesAndNewlines)
    } else {
        throw Failure(description: "Could not download Lucide's license.")
    }

    let file = IconGenerator.file(icons: icons, lucideVersion: version, license: license)
    let current = try? String(contentsOfFile: output, encoding: .utf8)
    if current != file {
        try file.write(toFile: output, atomically: true, encoding: .utf8)
    }
    let removed = (existing?.icons.count ?? 0) + downloaded.count - icons.count
    print(
        "\(outputName): \(icons.count) icons, \(downloaded.count) downloaded"
            + (removed > 0 ? ", \(removed) no longer used removed" : "") + "."
    )
}

do {
    try await run()
} catch {
    FileHandle.standardError.write(Data("error: \(error)\n".utf8))
    exit(1)
}
