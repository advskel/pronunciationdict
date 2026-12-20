import Foundation

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The texts of the Timing check in a Debug build (REQ-UI-32, D-369), each a key of the app's
/// String Catalog (REQ-UI-4).
extension DisplayTexts {  // swiftlint:disable:this extension_access_modifier
    /// REQ-UI-32: the Settings row and the screen of the Timing check.
    public static var timingCheck: LocalizedStringResource {
        LocalizedStringResource(
            "Timing check", comment: "REQ-UI-32: the Debug-only Settings row and its screen")
    }

    /// REQ-UI-32: the button that starts the check, the same word as the evaluation's.
    public static var startTiming: LocalizedStringResource {
        startEvaluation
    }

    /// REQ-UI-32: what the screen says while the check runs.
    public static var timingRunning: LocalizedStringResource {
        LocalizedStringResource(
            "Timing on the full dictionary…", comment: "REQ-UI-32: the Timing check is running")
    }

    /// REQ-UI-32: the button that shares the figures.
    public static var shareFigures: LocalizedStringResource {
        LocalizedStringResource("Share figures", comment: "REQ-UI-32: shares the check's figures")
    }

    /// REQ-UI-32: what the screen says when the dictionary could not be timed.
    public static var timingFailed: LocalizedStringResource {
        LocalizedStringResource(
            "The dictionary could not be timed.",
            comment: "REQ-UI-32: the Timing check could not open or read the dictionary")
    }
}
