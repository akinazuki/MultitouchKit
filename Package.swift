// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MultitouchKit",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "MultitouchKit",
            targets: ["MultitouchKit"]
        ),
    ],
    targets: [
        // C module for private MultitouchSupport framework
        .target(
            name: "CMultitouchSupport",
            dependencies: [],
            linkerSettings: [
                // Link to private framework at runtime
                .unsafeFlags([
                    "-Xlinker", "-F/System/Library/PrivateFrameworks",
                    "-Xlinker", "-framework", "-Xlinker", "MultitouchSupport"
                ])
            ]
        ),

        // Swift wrapper
        .target(
            name: "MultitouchKit",
            dependencies: ["CMultitouchSupport"]
        ),

        .testTarget(
            name: "MultitouchKitTests",
            dependencies: ["MultitouchKit"]
        ),
    ]
)
