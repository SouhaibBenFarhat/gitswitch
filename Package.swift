// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "GitSwitch",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "GitSwitch",
            path: "Sources/GitSwitch"
        )
    ]
)
