// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "svim",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "svim",
            targets: ["svim"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/migueldeicaza/SwiftTerm.git", from: "1.0.0"),
        .package(url: "https://github.com/a2/MessagePack.swift.git", from: "4.0.0")
    ],
    targets: [
        .executableTarget(
            name: "svim",
            dependencies: [
                .product(name: "SwiftTerm", package: "SwiftTerm"),
                .product(name: "MessagePack", package: "MessagePack.swift")
            ],
            path: "Sources/svim",
            resources: [
                .process("AppIcon.icns")
            ]
        )
    ]
)
