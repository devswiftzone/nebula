import Foundation
import PackagePlugin

/// `swift package nebula-icons`: downloads the Lucide icons each target's code uses
/// into the target's `NebulaIcons.generated.swift`.
///
/// ```sh
/// swift package --allow-network-connections all:443 --allow-writing-to-package-directory nebula-icons
/// ```
///
/// Options: `--target <name>` (repeatable; by default every target that imports
/// NebulaIcons), `--lucide-version <version>`, and `--icon <name>` (repeatable)
/// for icons the code names in a way the tool cannot see.
@main
struct NebulaIconsPlugin: CommandPlugin {
    func performCommand(context: PluginContext, arguments: [String]) async throws {
        var extractor = ArgumentExtractor(arguments)
        let targetNames = extractor.extractOption(named: "target")
        let version = extractor.extractOption(named: "lucide-version").last
        let icons = extractor.extractOption(named: "icon")

        let targets = try context.package.targets(
            named: targetNames.isEmpty ? context.package.targets.map(\.name) : targetNames
        )
        .compactMap { $0 as? SwiftSourceModuleTarget }
        .filter { target in
            !targetNames.isEmpty
                || target.sourceFiles(withSuffix: "swift").contains { file in
                    (try? String(contentsOf: file.url, encoding: .utf8))?.contains("import NebulaIcons") == true
                }
        }
        guard !targets.isEmpty else {
            Diagnostics.remark("No target imports NebulaIcons.")
            return
        }

        let tool = try context.tool(named: "nebula-icons")
        for target in targets {
            var toolArguments = ["--output", target.directoryURL.appending(path: "NebulaIcons.generated.swift").path()]
            if let version { toolArguments += ["--lucide-version", version] }
            for icon in icons { toolArguments += ["--icon", icon] }
            toolArguments += target.sourceFiles(withSuffix: "swift").map { $0.url.path() }

            let process = Process()
            process.executableURL = tool.url
            process.arguments = toolArguments
            print("\(target.name):")
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                throw NebulaIconsError(description: "nebula-icons failed for \(target.name).")
            }
        }
    }
}

struct NebulaIconsError: Error, CustomStringConvertible {
    let description: String
}
