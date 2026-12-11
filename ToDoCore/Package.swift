// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ToDoCore",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ToDoCore", targets: ["ToDoCore"]),
    ],
    targets: [
        .target(name: "ToDoCore"),
        .testTarget(name: "ToDoCoreTests", dependencies: ["ToDoCore"]),
    ]
)
