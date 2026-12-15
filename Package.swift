// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Jack",
    platforms: [.macOS(.v14)],
    targets: [
        // Plain logic with no Apple UI frameworks, so it can be tested anywhere.
        .target(name: "JackCore", path: "Sources/JackCore"),
        .executableTarget(name: "Jack", dependencies: ["JackCore"], path: "Sources/Jack"),
        .testTarget(name: "JackCoreTests", dependencies: ["JackCore"], path: "Tests/JackCoreTests"),
    ]
)
