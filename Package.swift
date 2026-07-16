// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "GitSwitch",
    platforms: [.macOS(.v14)],
    targets: [
        // Pure logic (config parsing, contribution models, smoothing) — no AppKit,
        // so it stays unit-testable.
        .target(
            name: "GitSwitchCore",
            path: "Sources/GitSwitchCore"
        ),
        .executableTarget(
            name: "GitSwitch",
            dependencies: ["GitSwitchCore"],
            path: "Sources/GitSwitch"
        ),
        .testTarget(
            name: "GitSwitchCoreTests",
            dependencies: ["GitSwitchCore"],
            path: "Tests/GitSwitchCoreTests"
        ),
    ]
)
