import Foundation

/// What the review's last step reads (REQ-REV-12): the accepted answers of `order`, `say`, `looks`,
/// `sounds`, and `natives`, and the definitions the lines give.
internal struct ReviewInputs: Sendable {
    /// Nothing: no spelling is reviewed.
    internal static let empty = Self(answers: .empty, looks: .empty, definitions: .empty)

    /// The accepted answers of `order` and `say`.
    internal var answers: SpellingAnswers

    /// What the second reviewers said.
    internal var looks: LookAnswers

    /// Wiktionary's definitions of the split words.
    internal var definitions: WordDefinitions

    /// What the second reviewers said of the doubtful pronunciations (REQ-REV-15).
    internal var sounds = SoundAnswers.empty

    /// The accepted answers of `natives` (REQ-REV-16).
    internal var natives = NativeAnswers.empty

    /// The names that the answers of `world-names` add (REQ-REV-17, D-476).
    internal var worldNames = AddedNames.empty

    /// The search keys of the names of the direct calls, which get no second look (D-503).
    internal var unreviewedKeys: Set<String> = []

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
            definitions: .empty,
            sounds: try SoundAnswers.read(folder: folder, path: path),
            natives: try NativeAnswers.read(folder: folder, path: path)
        )
    }
}
