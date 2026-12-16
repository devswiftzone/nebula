// swift-tools-version: 6.2

import PackageDescription

// The pages both demos serve, written with Nebula.
let package = Package(
    name: "DemoPages",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DemoPages", targets: ["DemoPages"])
    ],
    dependencies: [
        .package(name: "Nebula", path: "../..")
    ],
    targets: [
        .target(
            name: "DemoPages",
            dependencies: [
                .product(name: "Nebula", package: "Nebula"),
                .product(name: "NebulaUI", package: "Nebula"),
                .product(name: "NebulaIcons", package: "Nebula"),
            ]
        )
    ]
)
