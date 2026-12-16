// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "HummingbirdDemo",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(name: "Nebula", path: "../.."),
        .package(path: "../DemoPages"),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.0.0"),
    ],
    targets: [
        .executableTarget(
            name: "HummingbirdDemo",
            dependencies: [
                .product(name: "NebulaHummingbird", package: "Nebula"),
                .product(name: "DemoPages", package: "DemoPages"),
                .product(name: "Hummingbird", package: "hummingbird"),
            ]
        )
    ]
)
