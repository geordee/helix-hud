// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HUD",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "HUD",
            path: "Sources/HUD"
        )
    ]
)
