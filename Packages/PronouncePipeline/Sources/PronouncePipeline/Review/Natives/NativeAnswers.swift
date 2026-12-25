import Foundation

/// The accepted answers of the review's list `natives` (REQ-REV-16).
internal struct NativeAnswers: Sendable {
    /// No answers.
    internal static let empty = Self(answers: [])

    /// The answers.
    internal let answers: [NativeAnswer]

    /// The spellings asked about, by `NativeSubject.identity(of:)`.
    internal let asked: Set<String>

    /// The lines asked, by their fingerprint.
    internal var fingerprints: Set<String> {
        Set(answers.map { NativeLine(name: $0.name, forms: $0.forms).fingerprint })
    }

    /// Holds the answers.
    ///
    /// - Parameter answers: The answers.
    internal init(answers: [NativeAnswer]) {
        self.answers = answers
        asked = Set(
            answers.flatMap { answer in
                answer.forms.map { $0.identity(of: answer.name) }
            })
    }

    /// Reads the files `natives-<n>.jsonl` of a folder.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        var read: [NativeAnswer] = []
        for name in ReviewChunkName.accepted(.natives, in: folder) {
            let file = "\(name).\(PipelineConstants.recordsExtension)"
            let lines: [NativeAnswer] = try CategoryLines.read(
                folder.appendingPathComponent(file), path: "\(path)/\(file)")
            read += lines
        }
        return Self(answers: read)
    }

    /// The spellings that one reviewer found wrong, each with the question for a second one.
    ///
    /// - Parameter popularity: The figures of the search keys.
    /// - Returns: The spellings by `NativeSubject.identity(of:)`.
    internal func doubted(popularity: (String) -> Int) -> [String: ReviewProposal] {
        var found: [String: ReviewProposal] = [:]
        for answer in answers {
            for place in answer.wrong where answer.forms.indices.contains(place) {
                let form = answer.forms[place]
                found[form.identity(of: answer.name)] = form.proposal(
                    of: answer.name, popularity: popularity(answer.name))
            }
        }
        return found
    }

    /// The spellings that two reviewers found wrong, which the merge does not read.
    ///
    /// - Parameter looks: What the second reviewers said.
    /// - Returns: The spellings by `NativeSubject.identity(of:)`.
    internal func struckOut(by looks: LookAnswers) -> Set<String> {
        Set(doubted { _ in 0 }.filter { looks.verdict(on: $0.value) == .agreed }.keys)
    }
}
