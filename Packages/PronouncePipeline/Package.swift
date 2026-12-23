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
        .package(path: "../PronounceKit"),
        // The dictionary writer's types, which the merge fills (`02` §1); GRDB comes with
        // it, on the line D-89 fixes.
        .package(path: "../PronounceStore"),
        // The model engines, so the evaluation runs the engines and checks that ship (`02` §1,
        // REQ-FB-10, D-136); swift-bart-g2p comes with it, on the line D-258 fixes.
        .package(path: "../PronounceFallback"),
        // The cards the app shows, which the review's lines are made from (`02` §1, REQ-REV-5).
        .package(path: "../PronounceFlow"),
        // The command line (D-26), on its 1.8 line with 1.8.2 locked in Package.resolved (P-VER-9,
        // D-95).
        .package(url: "https://github.com/apple/swift-argument-parser.git", "1.8.2"..<"1.9.0"),
        // Cleans the HTML inside Wikipedia's wikitext (D-26, D-156), on its 2.15 line with 2.15.0
        // locked in Package.resolved (P-VER-9).
        .package(url: "https://github.com/scinfu/SwiftSoup.git", "2.15.0"..<"2.16.0"),
    ],
    targets: [
        .executableTarget(
            name: "PronouncePipeline",
            dependencies: [
                .product(name: "PronounceKit", package: "PronounceKit"),
                .product(name: "PronounceStore", package: "PronounceStore"),
                .product(name: "PronounceFallback", package: "PronounceFallback"),
                .product(name: "PronounceFlow", package: "PronounceFlow"),
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftSoup", package: "SwiftSoup"),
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
