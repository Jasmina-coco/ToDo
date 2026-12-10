// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KunlarimCore",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "KunlarimCore", targets: ["KunlarimCore"]),
    ],
    targets: [
        .target(name: "KunlarimCore"),
        .testTarget(name: "KunlarimCoreTests", dependencies: ["KunlarimCore"]),
    ]
)
