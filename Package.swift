// swift-tools-version: 6.2

import Foundation
import PackageDescription

let package = Package(
    name: "Nebula",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .tvOS(.v17),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "Nebula", targets: ["Nebula"]),
        .library(name: "NebulaAssets", targets: ["NebulaAssets"]),
        .library(name: "NebulaVapor", targets: ["NebulaVapor"]),
        .library(name: "NebulaHummingbird", targets: ["NebulaHummingbird"]),
        .library(name: "NebulaUI", targets: ["NebulaUI"]),
        .library(name: "NebulaIcons", targets: ["NebulaIcons"]),
        .plugin(name: "NebulaIconsPlugin", targets: ["NebulaIconsPlugin"]),
    ],
    traits: [
        .trait(
            name: "Vapor5",
            description: "Builds NebulaVapor for Vapor 5 (beta) instead of Vapor 4."
        )
    ],
    dependencies: [
        // Vapor 4, or Vapor 5 with the Vapor5 trait. The prerelease upper bound
        // lets an app that requires a Vapor 5 beta resolve it; an app that
        // requires Vapor 4 still gets Vapor 4.
        .package(url: "https://github.com/vapor/vapor.git", "4.115.0"..<"6.0.0-alpha"),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.0.0"),
        .package(url: "https://github.com/apple/swift-http-types.git", from: "1.0.0"),
        // Already a Hummingbird dependency; NebulaHummingbird uses it to close live
        // connections on graceful shutdown.
        .package(url: "https://github.com/swift-server/swift-service-lifecycle.git", from: "2.1.0"),
    ],
    targets: [
        // The HTML DSL, htmx and Alpine.js. No dependencies, no Foundation.
        .target(name: "Nebula"),
        // SwiftUI-style layout, styles and server actions on top of the DSL. No dependencies.
        .target(name: "NebulaUI", dependencies: ["Nebula"]),
        // Icons drawn inline as SVG. The icons themselves are generated in each app, by
        // `swift package nebula-icons`, with only the ones the app uses.
        .target(name: "NebulaIcons", dependencies: ["NebulaUI"]),
        .target(name: "NebulaIconsGenerator"),
        .executableTarget(name: "nebula-icons", dependencies: ["NebulaIconsGenerator"]),
        .plugin(
            name: "NebulaIconsPlugin",
            capability: .command(
                intent: .custom(
                    verb: "nebula-icons",
                    description: "Downloads the Lucide icons your code uses into NebulaIcons.generated.swift"
                ),
                permissions: [
                    .allowNetworkConnections(
                        scope: .all(ports: [443]),
                        reason: "Downloads the Lucide icons your code uses from unpkg.com"
                    ),
                    .writeToPackageDirectory(reason: "Writes the icons to NebulaIcons.generated.swift in each target"),
                ]
            ),
            dependencies: ["nebula-icons"]
        ),
        // htmx and Alpine.js, embedded as Swift source so they ship inside the binary.
        .target(name: "NebulaAssets", dependencies: ["Nebula"]),
        .target(
            name: "NebulaVapor",
            dependencies: [
                "Nebula",
                "NebulaAssets",
                .product(name: "Vapor", package: "vapor"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ]
        ),
        .target(
            name: "NebulaHummingbird",
            dependencies: [
                "Nebula",
                "NebulaAssets",
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
                .product(name: "ServiceLifecycle", package: "swift-service-lifecycle"),
            ]
        ),
        .testTarget(name: "NebulaTests", dependencies: ["Nebula", "NebulaAssets"]),
        .testTarget(name: "NebulaUITests", dependencies: ["NebulaUI"]),
        .testTarget(name: "NebulaIconsTests", dependencies: ["NebulaIcons"]),
        .testTarget(name: "NebulaIconsGeneratorTests", dependencies: ["NebulaIconsGenerator"]),
        .testTarget(
            name: "NebulaVaporTests",
            dependencies: [
                "NebulaVapor",
                .product(name: "VaporTesting", package: "vapor"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ]
        ),
        .testTarget(
            name: "NebulaHummingbirdTests",
            dependencies: [
                "NebulaHummingbird",
                .product(name: "HummingbirdTesting", package: "hummingbird"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ]
        ),
    ]
)

// The DocC plugin is only needed to build the documentation, so it is added on
// demand and package users never fetch it: NEBULA_DOCS=1 swift package generate-documentation
if ProcessInfo.processInfo.environment["NEBULA_DOCS"] != nil {
    package.dependencies.append(
        .package(url: "https://github.com/swiftlang/swift-docc-plugin.git", from: "1.4.0")
    )
}
