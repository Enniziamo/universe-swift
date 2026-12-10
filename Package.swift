// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Universe",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "Universe",
            path: "Sources/Universe"
        )
    ]
)
