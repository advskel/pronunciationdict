// swift-tools-version: 6.4

import PackageDescription

// SwiftPM's manifests name their constant `package`, so it cannot take the prefix that SwiftLint
// asks of a top-level constant.

/// The command-line tool `pronounce-pipeline`, which builds the dictionary.
///
/// It runs on the development Mac only. It is never linked into the app or added to the Xcode
/// project (REQ-ARCH-3).
internal let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "PronouncePipeline",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(
            name: "pronounce-pipeline",
            targets: ["PronouncePipeline"]
        )
    ],
    dependencies: [
        // Shared with the app so key folding, IPA validation, and notation
        // conversion each have exactly one implementation (REQ-ARCH-2).
        .package(path: "../PronounceKit")
    ],
    targets: [
        .executableTarget(
            name: "PronouncePipeline",
            dependencies: [
                .product(name: "PronounceKit", package: "PronounceKit")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
        .testTarget(
            name: "PronouncePipelineTests",
            dependencies: ["PronouncePipeline"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
    ]
)
