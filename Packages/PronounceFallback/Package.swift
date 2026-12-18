// swift-tools-version: 6.4

import PackageDescription

// SwiftPM's manifests name their constant `package`, so it cannot take the prefix that SwiftLint
// asks of a top-level constant.

/// The model engines that answer when the dictionary has no entry, and how their answers become
/// entries (`07` §4, A-12, D-258).
///
/// The app and the pipeline's evaluation run the same engines and checks (REQ-FB-10). The small
/// model, swift-bart-g2p, is pinned to its 0.4 line, the resolved file fixing the release in use
/// (P-VER-8, D-258). iOS 18 is the app's minimum (P-VER-1); macOS is listed for `swift test`.
internal let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "PronounceFallback",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "PronounceFallback",
            targets: ["PronounceFallback"]
        )
    ],
    dependencies: [
        .package(path: "../PronounceKit"),
        .package(
            url: "https://github.com/Jud/swift-bart-g2p.git", .upToNextMinor(from: "0.4.0")),
    ],
    targets: [
        .target(
            name: "PronounceFallback",
            dependencies: [
                "PronounceKit",
                .product(name: "BARTG2P", package: "swift-bart-g2p"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
        .testTarget(
            name: "PronounceFallbackTests",
            dependencies: ["PronounceFallback", "PronounceKit"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
    ]
)
