import Foundation
import PronounceKit

/// Imports the source `generated`: the accepted chunks of AI answers in `data/generated/`,
/// only the files named `<list>-<number>.jsonl`, never the log or the instructions (`05` §3,
/// REQ-GEN-7, D-323).
///
/// After them come the answers of the direct calls, `data/direct/` (REQ-GEN-12).
///
/// Each pronunciation was saved with `reviewed` false (D-323); the merge labels and flags them
/// (REQ-MRG-4, REQ-MRG-9, D-320).
internal enum GeneratedImporter {
    /// Reads every accepted chunk.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The records, chunk by chunk.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that breaks a rule of
    ///   the record format (REQ-IMP-2).
    internal static func importChunks(root: URL) throws(PipelineError) -> ImportResult {
        var records = try AcceptedChunks.read(root: root).records
        records += try names(root: root)
        records += try people(root: root)
        // D-521: the lists refuse such a name today, but some were asked and answered.
        let isNoName = { (record: Record) in
            record.kind == .name && NameLetters.isNoName(record.spelling)
        }
        return ImportResult(
            rowsRead: records.count,
            records: records.filter { !isNoName($0) },
            rejects: records.filter(isNoName).map { record in
                RejectedRow(location: record.spelling, reason: .noName, text: record.spelling)
            },
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }

    /// Reads the names of the direct calls, the Japanese ones with JMnedict's characters (D-496).
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The records.
    /// - Throws: `PipelineError` for a file that is missing or cannot be read.
    private static func names(root: URL) throws(PipelineError) -> [Record] {
        let answers = try DirectAnswers(list: .missingNames, root: root).records()
        guard answers.contains(where: JapaneseNames.isWritten) else {
            return answers
        }
        let file = try RawFile.checked(
            PipelineConstants.jmnedict.rawValue, root: root, manifest: Manifest.read(root: root))
        let names = try JapaneseNames(url: file.url, path: file.path)
        return answers.map(names.corrected)
    }

    /// The well-known people with an answer, each with Wikidata's description (D-495, D-406).
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The records; none without an answer, for which Wikidata's files are not needed.
    /// - Throws: `PipelineError` for a file that cannot be read.
    private static func people(root: URL) throws(PipelineError) -> [Record] {
        let answers = try DirectAnswers(list: .knownPeople, root: root).records()
        guard !answers.isEmpty else {
            return []
        }
        let people = try KnownPeople(root: root, manifest: Manifest.read(root: root)).people
        let abouts = Dictionary(people.map { (ExactText($0.name), $0.about) }) { first, _ in first }
        var records: [Record] = []
        for answer in answers {
            records.append(
                try person(answer, about: abouts[ExactText(answer.spelling)] ?? ""))
        }
        return records
    }

    /// The `person` of an answer (D-495).
    ///
    /// An answer may name a language and give nothing in it. Only a `name` can say so by itself
    /// (`04` §2), so a person keeps the American sound alone.
    ///
    /// - Parameters:
    ///   - answer: The answer, a `name`.
    ///   - about: Wikidata's description; empty when it has none.
    /// - Returns: The record.
    /// - Throws: `PipelineError.mergeFailed` for one that breaks a rule, so that none is lost
    ///   unseen.
    internal static func person(_ answer: Record, about: String) throws(PipelineError) -> Record {
        do {
            return try Record(
                spelling: answer.spelling,
                kind: .person,
                pronunciations: answer.pronunciations.filter { said in
                    !said.ipa.isEmpty || said.written != nil
                },
                context: answer.spelling,
                detail: about.isEmpty ? nil : about,
                reference: answer.reference
            )
        } catch {
            throw .mergeFailed(spelling: answer.spelling, reason: "\(error)")
        }
    }
}
