// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ToDoCore",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ToDoCore", targets: ["ToDoCore"]),
        .library(name: "ToDoCloud", targets: ["ToDoCloud"]),
    ],
    dependencies: [
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.55.8"),
    ],
    targets: [
        .target(name: "ToDoCore"),
        .target(name: "ToDoCloud", dependencies: [
            "ToDoCore",
            .product(name: "Supabase", package: "supabase-swift"),
        ]),
        .testTarget(name: "ToDoCoreTests", dependencies: ["ToDoCore"]),
        .testTarget(name: "ToDoCloudTests", dependencies: ["ToDoCloud"]),
    ]
)
