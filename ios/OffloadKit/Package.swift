// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OffloadKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "OffloadKit", targets: ["OffloadKit"])
    ],
    dependencies: [
        .package(path: "../OffloadCore")
    ],
    targets: [
        .target(name: "OffloadKit", dependencies: ["OffloadCore"], resources: [.copy("Prompts")]),
        .executableTarget(name: "Evals", dependencies: ["OffloadKit", "OffloadCore"]),
        .testTarget(name: "OffloadKitTests", dependencies: ["OffloadKit", "OffloadCore"], exclude: ["Fixtures"])
    ]
)
