@testable import PronounceGate

/// How the tests of the doc-comment rule run the checker.
internal enum CheckerHarness {
    /// Runs the checker on a source text.
    ///
    /// - Parameter source: The text of a Swift file.
    /// - Returns: Each finding as `line: message`, without the rule's ID.
    internal static func messages(_ source: String) -> [String] {
        DocCommentChecker.findings(in: source, path: "File.swift").map { finding in
            "\(finding.line): \(finding.message.replacingOccurrences(of: " (REQ-DEV-4)", with: ""))"
        }
    }
}
