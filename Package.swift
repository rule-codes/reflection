// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "reflection",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Reflection", targets: ["Reflection"]),
        .library(name: "Reflection Test Support", targets: ["Reflection Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/byte", branch: "main")
    ],
    targets: [
        .target(
            name: "Reflection",
            dependencies: [
                .product(name: "Byte", package: "byte")
            ],
            path: "Sources/Reflection"
        ),

        .target(
            name: "Reflection Test Support",
            dependencies: [
                .target(name: "Reflection")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Reflection Tests",
            dependencies: [
                .target(name: "Reflection"),
                .target(name: "Reflection Test Support"),
            ],
            path: "Tests/Reflection Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
