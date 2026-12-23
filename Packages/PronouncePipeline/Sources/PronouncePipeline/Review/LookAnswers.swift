import Foundation

/// What the second reviewers said of the proposed changes (REQ-REV-10).
internal struct LookAnswers: Sendable {
    /// No answers.
    internal static let empty = Self(agreed: [:])

    /// Whether the second reviewer picked the proposed version, by the proposal's `identity`.
    private let agreed: [String: Bool]

    /// The changes asked about, by their `identity`.
    internal var identities: Set<String> { Set(agreed.keys) }

    /// Holds the answers.
    ///
    /// - Parameter agreed: Whether the proposed version was picked, by the proposal's `identity`.
    internal init(agreed: [String: Bool]) {
        self.agreed = agreed
    }

    /// Reads the files `looks-<n>.jsonl` of a folder.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        var picked: [String: Bool] = [:]
        for name in ReviewChunkName.accepted(.looks, in: folder) {
            let file = "\(name).\(PipelineConstants.recordsExtension)"
            let answers: [LookAnswer] = try CategoryLines.read(
                folder.appendingPathComponent(file), path: "\(path)/\(file)")
            for answer in answers {
                picked[answer.identity] = answer.isAgreed
            }
        }
        return Self(agreed: picked)
    }

    /// What the second reviewer said of a proposal.
    ///
    /// - Parameter proposal: The proposal.
    /// - Returns: The verdict.
    internal func verdict(on proposal: ReviewProposal) -> LookVerdict {
        switch agreed[proposal.identity] {
        case .none:
            .notAsked

        case .some(true):
            .agreed

        case .some(false):
            .refused
        }
    }
}
