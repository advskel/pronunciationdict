// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "PronounceKit",
    // iOS 18 is the app's minimum (P-VER-1). macOS is listed so that
    // `swift test` and the pipeline run on the development Mac.
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "PronounceKit",
            targets: ["PronounceKit"]
        ),
    ],
    // No dependencies, by design (REQ-ARCH-1).
    targets: [
        .target(
            name: "PronounceKit",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
        .testTarget(
            name: "PronounceKitTests",
            dependencies: ["PronounceKit"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
    ]
)
