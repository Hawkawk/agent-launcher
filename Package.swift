// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "AgentLauncher",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(
            name: "AgentLauncher",
            path: "Sources/AgentLauncher",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
