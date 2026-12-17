// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Benchmarks",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(name: "Nebula", path: "..")
    ],
    targets: [
        .executableTarget(
            name: "RenderingBench",
            dependencies: [
                .product(name: "Nebula", package: "Nebula")
            ]
        )
    ]
)
