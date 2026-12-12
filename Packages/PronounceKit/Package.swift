// swift-tools-version: 6.4

import PackageDescription

// SwiftPM's manifests name their constant `package`, so it cannot take the prefix that SwiftLint
// asks of a top-level constant.

/// The app's core pronunciation logic, as a pure-Swift package.
///
/// It has no dependencies, by design (REQ-ARCH-1). iOS 18 is the app's minimum (P-VER-1). macOS is
/// listed so that `swift test` and the pipeline run on the development Mac.
internal let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "PronounceKit",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "PronounceKit",
            targets: ["PronounceKit"]
        )
    ],
    targets: [
        .target(
            name: "PronounceKit",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
        .testTarget(
            name: "PronounceKitTests",
            dependencies: ["PronounceKit"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
    ]
)
