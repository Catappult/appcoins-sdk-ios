// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AppCoinsSDK",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        // Products define the executables and libraries a package produces, and make them visible to other packages.
        .library(
            name: "AppCoinsSDK",
            targets: ["AppCoinsSDK"]),
    ],
    dependencies: [
        // Dependencies declare other packages that this package depends on.
        .package(url: "https://github.com/web3swift-team/web3swift.git", .upToNextMinor(from: "3.3.0")),
        .package(url: "https://github.com/krzyzanowskim/CryptoSwift.git", .upToNextMinor(from: "1.5.1")),
        // Wide ranges so apps already using other major versions (like the Aptoide store) can resolve them
        .package(url: "https://github.com/devicekit/DeviceKit.git", "4.0.0"..<"6.0.0"),
        .package(url: "https://github.com/CSolanaM/SkeletonUI.git", "1.0.0"..<"3.0.0")
    ],
    targets: [
        // Targets are the basic building blocks of a package. A target can define a module or a test suite.
        // Targets can depend on other targets in this package, and on products in packages this package depends on.
        .target(
            name: "AppCoinsSDK",
            dependencies: [
                .product(name: "CryptoSwift", package: "CryptoSwift"),
                .product(name: "web3swift", package: "web3swift"),
                .product(name: "DeviceKit", package: "DeviceKit"),
                .product(name: "SkeletonUI", package: "SkeletonUI")
            ],
            resources: [.process("Localization")]),
        .testTarget(
            name: "AppCoinsSDKTests",
            dependencies: ["AppCoinsSDK"])
    ]
)
