// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "EngMaster",
    defaultLocalization: "zh",
    platforms: [
        .macOS("14.0")
    ],
    products: [
        .executable(
            name: "EngMaster",
            targets: ["EngMaster"]),
    ],
    targets: [
        .executableTarget(
            name: "EngMaster",
            path: "EngMaster",
            resources: [.process("Resources")]
        ),
    ]
)
