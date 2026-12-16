// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "VaporDemo",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(name: "Nebula", path: "../.."),
        .package(path: "../DemoPages"),
        .package(url: "https://github.com/vapor/vapor.git", from: "4.115.0"),
    ],
    targets: [
        .executableTarget(
            name: "VaporDemo",
            dependencies: [
                .product(name: "NebulaVapor", package: "Nebula"),
                .product(name: "DemoPages", package: "DemoPages"),
                .product(name: "Vapor", package: "vapor"),
            ]
        )
    ]
)
