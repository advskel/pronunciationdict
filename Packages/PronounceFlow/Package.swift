// swift-tools-version: 6.4

import PackageDescription

// SwiftPM's manifests name their constant `package`, so it cannot take the prefix that SwiftLint
// asks of a top-level constant.

/// The logic behind the app's screens: the lookup flow, the state of each screen, and the result
/// cards built from entries (D-124). Steps 6 and 7 ask `PronounceFallback`'s engines (A-12).
///
/// It sits between the app and the packages it uses, so that its flows are tested on the Mac,
/// below the screen (D-59). It never imports GRDB: database code stays in `PronounceStore`
/// (REQ-ARCH-2). iOS 18 is the app's minimum (P-VER-1); macOS is listed for `swift test`.
internal let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "PronounceFlow",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "PronounceFlow",
            targets: ["PronounceFlow"]
        )
    ],
    dependencies: [
        .package(path: "../PronounceFallback"),
        .package(path: "../PronounceKit"),
        .package(path: "../PronounceStore"),
    ],
    targets: [
        .target(
            name: "PronounceFlow",
            dependencies: ["PronounceFallback", "PronounceKit", "PronounceStore"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
        .testTarget(
            name: "PronounceFlowTests",
            dependencies: ["PronounceFallback", "PronounceFlow", "PronounceKit", "PronounceStore"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
    ]
)
