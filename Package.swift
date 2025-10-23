// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "TotalMixBridge",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "TotalMixBridge",
            targets: ["TotalMixBridge"]
        )
    ],
    dependencies: [
        // SwiftOSC for OSC protocol implementation
        .package(url: "https://github.com/ExistentialAudio/SwiftOSC.git", from: "1.3.0")
    ],
    targets: [
        .executableTarget(
            name: "TotalMixBridge",
            dependencies: ["SwiftOSC"],
            path: "Sources/TotalMixBridge",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "TotalMixBridgeTests",
            dependencies: ["TotalMixBridge"],
            path: "Tests/TotalMixBridgeTests"
        )
    ]
)
