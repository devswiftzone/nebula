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
