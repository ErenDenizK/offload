// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OffloadCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "OffloadCore", targets: ["OffloadCore"])
    ],
    targets: [
        .target(name: "OffloadCore"),
        .testTarget(name: "OffloadCoreTests", dependencies: ["OffloadCore"])
    ]
)
