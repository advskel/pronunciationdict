import Foundation

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The texts of the evaluation run in a Debug build (D-294), each a key of the app's String
/// Catalog (REQ-UI-4).
extension DisplayTexts {  // swiftlint:disable:this extension_access_modifier
    /// D-294: the Settings row and the screen of the evaluation run.
    public static var runEvaluation: LocalizedStringResource {
        LocalizedStringResource(
            "Run evaluation", comment: "D-294: the Debug-only Settings row and its screen")
    }

    /// D-294: the button that starts the run.
    public static var startEvaluation: LocalizedStringResource {
        LocalizedStringResource("Start", comment: "D-294: starts the evaluation run")
    }

    /// D-294: the button that shares the answers file.
    public static var shareAnswers: LocalizedStringResource {
        LocalizedStringResource("Share answers", comment: "D-294: shares the answers file")
    }

    /// D-294: what the screen says when the answers file could not be written.
    public static var evaluationFailed: LocalizedStringResource {
        LocalizedStringResource(
            "The answers file could not be written.",
            comment: "D-294: the evaluation run could not write its file")
    }

    /// D-294: what the screen says when the build carries no evaluation set.
    public static var evaluationMissingSet: LocalizedStringResource {
        LocalizedStringResource(
            "testset.jsonl is not in this build.",
            comment: "D-294: a build without the evaluation set")
    }

    /// D-294: how far the run has gone.
    ///
    /// - Parameters:
    ///   - done: The items answered.
    ///   - total: The items in the set.
    /// - Returns: The line, such as "Asked 12 of 361".
    public static func evaluationProgress(done: Int, total: Int) -> String {
        String(localized: evaluationProgressText(String(done), total: String(total)))
    }
}
