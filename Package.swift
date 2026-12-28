// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AubeCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "AubeCore", targets: ["AubeCore"])],
    targets: [
        .target(name: "AubeCore", path: "Sources/AubeCore"),
        .testTarget(name: "AubeCoreTests", dependencies: ["AubeCore"], path: "Tests/AubeCoreTests")
    ]
)
