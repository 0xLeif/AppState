// swift-tools-version: 6.0

import PackageDescription

// Standalone benchmark harness for measuring AppState runtime performance.
// Kept as a separate package so the product manifest and Sources stay untouched.
let package = Package(
    name: "AppStateBenchmarks",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [
        .package(path: "..")
    ],
    targets: [
        .executableTarget(
            name: "appstate-bench",
            dependencies: [
                .product(name: "AppState", package: "AppState")
            ]
        )
    ]
)