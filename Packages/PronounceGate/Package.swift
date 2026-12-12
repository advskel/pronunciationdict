// swift-tools-version: 6.4

import PackageDescription

// SwiftPM's manifests name their constant `package`, so it cannot take the prefix that SwiftLint
// asks of a top-level constant.

/// The gate's own tools (D-57): the command-line tool `pronounce-gate` and its tests.
///
/// It runs on the development Mac only. It is never linked into the app or added to the Xcode
/// project (REQ-ARCH-3).
internal let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "PronounceGate",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(
            name: "pronounce-gate",
            targets: ["PronounceGate"]
        )
    ],
    dependencies: [
        // Apple's Swift parser, for the doc-comment checker (D-51). Pinned at P-VER-11.
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0")
    ],
    targets: [
        .executableTarget(
            name: "PronounceGate",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
        .testTarget(
            name: "PronounceGateTests",
            dependencies: [
                "PronounceGate",
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                // Warnings are errors in every target (REQ-DEV-7).
                .treatAllWarnings(as: .error),
            ]
        ),
    ]
)
