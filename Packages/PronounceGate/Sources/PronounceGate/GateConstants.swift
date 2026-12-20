/// The values of `docs/spec/00-parameters.md` that the gate's tools use, each cited by its ID
/// (REQ-ARCH-6).
internal enum GateConstants {
    /// P-DEV-1: the least share of a package's lines that its tests must cover, in percent.
    internal static let coverageFloorPercent = 90

    /// P-VER-5: the Swift version the gate runs with, its major and minor numbers (D-283).
    internal static let swiftVersion = "6.4"

    /// P-VER-9: the SwiftLint version the gate runs with (D-58).
    internal static let swiftLintVersion = "0.65.1"

    /// P-VER-5: the Xcode version the gate runs with (D-58).
    internal static let xcodeVersion = "27.3"

    /// P-VER-13: the app's name on the home screen (D-327).
    internal static let appName = "Say Me"

    /// P-UI-1: the smallest contrast between the accent color and each background it stands on,
    /// as WCAG 2 computes it (D-329).
    internal static let accentContrast = 4.5

    /// P-VER-7 to P-VER-9 and P-VER-11: each third-party package's version (REQ-SEC-2).
    ///
    /// Each is keyed by the identity a resolved-versions file gives it. Each but swift-syntax may
    /// move within its minor line in a manifest; the resolved files fix this one.
    internal static let pinnedPackages = [
        "grdb.swift": "7.12.1",
        "swift-bart-g2p": "0.4.0",
        "swift-argument-parser": "1.8.2",
        "swiftsoup": "2.15.0",
        "swift-syntax": "604.0.0",
    ]
}
