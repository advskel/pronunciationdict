// swift-tools-version: 6.4

import PackageDescription

// SwiftPM's manifests name their constant `package`, so it cannot take the prefix that SwiftLint
// asks of a top-level constant.

/// The dictionary file: its schema, its writer, and its read-only reader (`04` §3, §4).
///
/// All database code lives here (D-21, REQ-ARCH-2), on GRDB (D-20). GRDB stays on its 7.12 line,
/// with the resolved-versions file fixing the release in use (P-VER-7, D-89, REQ-SEC-2). iOS 18
/// is the app's minimum (P-VER-1); macOS is listed for `swift test` and the pipeline.
internal let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "PronounceStore",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "PronounceStore",
            targets: ["PronounceStore"]
        )
    ],
    dependencies: [
        .package(path: "../PronounceKit"),
        .package(url: "https://github.com/groue/GRDB.swift.git", .upToNextMinor(from: "7.12.1")),
    ],
    targets: [
        .target(
            name: "PronounceStore",
            dependencies: [
                "PronounceKit",
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
        .testTarget(
            name: "PronounceStoreTests",
            dependencies: [
                "PronounceStore",
                "PronounceKit",
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
    ]
)
