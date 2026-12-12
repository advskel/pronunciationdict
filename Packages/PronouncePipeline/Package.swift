// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "PronouncePipeline",
    // Runs on the development Mac only. It never ships in the app.
    platforms: [
        .macOS(.v15),
    ],
    products: [
        .executable(
            name: "pronounce-pipeline",
            targets: ["PronouncePipeline"]
        ),
    ],
    dependencies: [
        // Shared with the app so key folding, IPA validation, and notation
        // conversion each have exactly one implementation (PLAN.md section 9).
        .package(path: "../PronounceKit"),
    ],
    targets: [
        .executableTarget(
            name: "PronouncePipeline",
            dependencies: [
                .product(name: "PronounceKit", package: "PronounceKit"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
        .testTarget(
            name: "PronouncePipelineTests",
            dependencies: ["PronouncePipeline"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
    ]
)
