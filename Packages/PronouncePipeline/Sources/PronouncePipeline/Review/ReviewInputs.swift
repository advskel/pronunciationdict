import Foundation

/// What the review's last step reads (REQ-REV-12): the accepted answers of `order`, `say`, and
/// `looks`, and the definitions the lines give.
internal struct ReviewInputs: Sendable {
    /// Nothing: no spelling is reviewed.
    internal static let empty = Self(answers: .empty, looks: .empty, definitions: .empty)

    /// The accepted answers of `order` and `say`.
    internal var answers: SpellingAnswers

    /// What the second reviewers said.
    internal var looks: LookAnswers

    /// Wiktionary's definitions of the split words.
    internal var definitions: WordDefinitions

    /// Reads the accepted answers of a folder.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers, with no definitions.
    /// - Throws: `PipelineError` for a file that cannot be read.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        Self(
            answers: try SpellingAnswers.read(folder: folder, path: path),
            looks: try LookAnswers.read(folder: folder, path: path),
            definitions: .empty
        )
    }
}
