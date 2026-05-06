// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "rawbench",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "rawbench",
            path: "Sources/rawbench"
        )
    ]
)
