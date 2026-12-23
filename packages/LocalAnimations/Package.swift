// swift-tools-version:5.5

import PackageDescription

let portableTargets: [Target] = [
    .target(name: "FolderIconRules"),
    .testTarget(name: "FolderIconRulesTests", dependencies: ["FolderIconRules"]),
]

#if os(macOS)
let package = Package(
    name: "LocalAnimations",
    platforms: [.macOS(.v10_13)],
    products: [
        .library(name: "LocalAnimations", targets: ["LocalAnimations"]),
    ],
    dependencies: [
        .package(name: "BoundedInflate", path: "../BoundedInflate"),
        .package(name: "Loom", path: "../Loom"),
        .package(name: "SharedCore", path: "../SharedCore"),
        .package(name: "LottiePlayer", path: "../LottiePlayer"),
        .package(name: "TelegramUtils", path: "../TelegramUtils"),
        .package(name: "TelegramContext", path: "../TelegramContext"),
        .package(name: "TelegramTheme", path: "../TelegramTheme"),
    ],
    targets: portableTargets + [
        .target(
            name: "LocalAnimations",
            dependencies: [
                "FolderIconRules",
                .product(name: "ContentDigest", package: "BoundedInflate"),
                .product(name: "LoomCore", package: "Loom"),
                .product(name: "LoomUI", package: "Loom"),
                .product(name: "SharedCore", package: "SharedCore"),
                .product(name: "LottiePlayer", package: "LottiePlayer", condition: nil),
                .product(name: "TelegramUtils", package: "TelegramUtils", condition: nil),
                .product(name: "TelegramContext", package: "TelegramContext", condition: nil),
                .product(name: "TelegramTheme", package: "TelegramTheme", condition: nil),
            ],
            path: "Sources/LocalAnimations",
            resources: [.copy("Resources/remote_animations.json")]),
        .testTarget(
            name: "LocalAnimationsTests",
            dependencies: ["LocalAnimations"],
            path: "Tests/LocalAnimationsTests"),
    ]
)
#else
let package = Package(
    name: "LocalAnimations",
    products: [.library(name: "FolderIconRules", targets: ["FolderIconRules"])],
    targets: portableTargets
)
#endif
