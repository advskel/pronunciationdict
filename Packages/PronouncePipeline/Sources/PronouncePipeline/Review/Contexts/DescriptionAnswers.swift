import Foundation

/// The accepted answers of the review's lists `contexts` and `search`, from `data/review/`
/// (REQ-REV-9).
internal struct DescriptionAnswers: Sendable {
    /// No answers.
    internal static let empty = Self(contexts: [], searches: [])

    /// The answers from the evidence, by what they are about.
    private let contexts: [DescriptionKey: DescriptionAnswer]

    /// The answers from a search of the web, by what they are about.
    private let searches: [DescriptionKey: DescriptionAnswer]

    /// What each answer is about, by the same without accents (D-508).
    private let plain: [DescriptionKey: DescriptionKey]

    /// The descriptions with an answer.
    internal var keys: Set<DescriptionKey> { Set(contexts.keys).union(searches.keys) }

    /// Indexes answers; of two about one description, the later counts.
    ///
    /// - Parameters:
    ///   - contexts: The answers from the evidence.
    ///   - searches: The answers from a search of the web.
    internal init(contexts: [DescriptionAnswer], searches: [DescriptionAnswer]) {
        self.contexts = Dictionary(contexts.map { ($0.key, $0) }) { _, later in later }
        self.searches = Dictionary(searches.map { ($0.key, $0) }) { _, later in later }
        let known = (contexts + searches).map(\.key)
        plain = Dictionary(zip(known.map(\.withoutAccents), known)) { first, _ in first }
    }

    /// Reads the files `contexts-<n>.jsonl` and `search-<n>.jsonl` of a folder.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/`.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        Self(
            contexts: try answers(of: .contexts, folder: folder, path: path),
            searches: try answers(of: .search, folder: folder, path: path)
        )
    }

    /// Reads a list's files.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - folder: The folder.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers, in the files' order.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    private static func answers(of list: ReviewList, folder: URL, path: String)
        throws(PipelineError) -> [DescriptionAnswer]
    {
        var answers: [DescriptionAnswer] = []
        for name in ReviewChunkName.accepted(list, in: folder) {
            answers += try CategoryLines.read(
                folder.appendingPathComponent("\(name).\(PipelineConstants.recordsExtension)"),
                path: "\(path)/\(name)")
        }
        return answers
    }

    /// What an answer about a description is kept under: the entry as it is spelled, or as it was
    /// before the merge gave it an accent or took one off it (D-508, D-512).
    ///
    /// - Parameter key: What the answer is about.
    /// - Returns: The key; the same where there is no answer.
    private func known(_ key: DescriptionKey) -> DescriptionKey {
        contexts[key] != nil || searches[key] != nil ? key : plain[key.withoutAccents] ?? key
    }

    /// The answer about a description: the one from the evidence, or for one it left open, the one
    /// from a search, if there is one.
    ///
    /// - Parameter key: What it is about.
    /// - Returns: The answer and the list it is of, or nil when it was never asked about.
    internal func answer(for key: DescriptionKey) -> (list: ReviewList, answer: DescriptionAnswer)?
    {
        let own = known(key)
        if let answer = contexts[own], answer.judgment != .open {
            return (.contexts, answer)
        }
        if let answer = searches[own] {
            return (.search, answer)
        }
        return contexts[own].map { (.contexts, $0) }
    }

    /// Whether the evidence left a description open, and no search was made: it is to be asked
    /// again with the second round of evidence, if it did not see that, or else looked up on the
    /// web (REQ-REV-8, D-449).
    ///
    /// - Parameter key: What it is about.
    /// - Returns: True when it is.
    internal func isLeftOpen(_ key: DescriptionKey) -> Bool {
        let own = known(key)
        return contexts[own]?.judgment == .open && searches[own] == nil
    }

    /// Whether the answer left open saw the second round of evidence.
    ///
    /// - Parameter key: What it is about.
    /// - Returns: True when it did.
    internal func sawCloserEvidence(_ key: DescriptionKey) -> Bool {
        contexts[known(key)]?.round == .closer
    }
}
