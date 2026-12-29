import Foundation
import PronounceKit

/// The answers for the missing names, read file by file, since the millions of them would not fit
/// in memory together (D-494, REQ-GEN-12).
internal struct DirectNames: Sendable {
    /// What one file gives.
    internal struct FileRecords: Sendable {
        /// The names, the Japanese ones with JMnedict's characters (D-496).
        internal let records: [Record]

        /// The answers for a title or several names, which the lists refuse today (D-521).
        internal let rejects: [RejectedRow]
    }

    /// How an answer with a Japanese form has its language, between two bars.
    private static let japaneseField = "|ja"

    /// The answers.
    private let answers: DirectAnswers

    /// The dictionary of Japanese names, when an answer needs it.
    private let japanese: JapaneseNames?

    /// The files of answers, in order.
    internal let files: [URL]

    /// Finds the answers.
    ///
    /// - Parameter root: The repository's folder.
    /// - Throws: `PipelineError` when a file cannot be read, JMnedict's among them.
    internal init(root: URL) throws(PipelineError) {
        answers = DirectAnswers(list: .missingNames, root: root)
        files = answers.files()
        let isNeeded = files.contains { file in
            FileManager.default.contents(atPath: file.path)?
                .contains(Self.japaneseField.utf8) == true
        }
        guard isNeeded else {
            japanese = nil
            return
        }
        let file = try RawFile.checked(
            PipelineConstants.jmnedict.rawValue, root: root, manifest: Manifest.read(root: root))
        japanese = try JapaneseNames(url: file.url, path: file.path)
    }

    /// The names of a file that have an answer, with the language of each one's native form.
    ///
    /// - Parameter file: The file.
    /// - Returns: The names; the language is empty where the answer has none.
    /// - Throws: `PipelineError.missingInput`.
    internal func answered(in file: URL) throws(PipelineError) -> [(
        name: String, language: String
    )] {
        try answers.lines(of: file).filter(ShortAnswer.isAnswered).map { line in
            (name: ShortAnswer.name(of: line), language: ShortAnswer.language(of: line))
        }
    }

    /// The records of a file.
    ///
    /// - Parameter file: The file.
    /// - Returns: The records.
    /// - Throws: `PipelineError`, as `DirectAnswers.records(of:)` does.
    internal func records(of file: URL) throws(PipelineError) -> FileRecords {
        let every = try answers.records(of: file).map { record in
            japanese?.corrected(record) ?? record
        }
        return FileRecords(
            records: every.filter { !NameLetters.isNoName($0.spelling) },
            rejects: every.filter { NameLetters.isNoName($0.spelling) }.map(RejectedRow.noName)
        )
    }
}
