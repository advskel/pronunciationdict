import Foundation
import PronounceKit

/// Imports the source `generated`: the accepted chunks of AI answers in `data/generated/`,
/// only the files named `<list>-<number>.jsonl`, never the log or the instructions (`05` §3,
/// REQ-GEN-7, D-323).
///
/// After them come the well-known people of the direct calls, `data/direct/` (REQ-GEN-12). The
/// missing names of those calls are too many to hold together, so `build` reads them by itself
/// (`DirectNames`).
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
        records += try people(root: root)
        // D-521: the lists refuse such a name today, but some were asked and answered.
        let isNoName = { (record: Record) in
            record.kind == .name && NameLetters.isNoName(record.spelling)
        }
        return ImportResult(
            rowsRead: records.count,
            records: records.filter { !isNoName($0) },
            rejects: records.filter(isNoName).map(RejectedRow.noName),
            nullsSkipped: 0,
            flapsWithoutT: []
        )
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
        let people = try KnownPeople(root: root, manifest: Manifest.read(root: root))
        let known = Dictionary(people.people.map { (ExactText($0.name), $0) }) { first, _ in first }
        let spellings = ArticleSpelling(
            of: answers.map(\.spelling),
            titles: people.titles,
            people: Set(known.keys),
            except: try SamePeople.read(root: root)
        )
        var records: [Record] = []
        for answer in answers where !spellings.replaced.contains(ExactText(answer.spelling)) {
            let spelling = spellings.spelling(of: answer.spelling)
            let person =
                known[ExactText(answer.spelling)]
                ?? spellings.asked[ExactText(spelling)].flatMap { known[ExactText($0)] }
            let isWhole = person.map { ExactText($0.label) == ExactText($0.name) } ?? true
            records.append(
                try Self.person(
                    answer,
                    spelled: spelling,
                    label: isWhole ? spelling : person?.label ?? spelling,
                    about: person?.about ?? ""
                ))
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
    ///   - spelling: How the person is spelled (D-537).
    ///   - label: Wikidata's label, the context: the name, perhaps with a title (D-526).
    ///   - about: Wikidata's description; empty when it has none.
    /// - Returns: The record.
    /// - Throws: `PipelineError.mergeFailed` for one that breaks a rule, so that none is lost
    ///   unseen.
    internal static func person(
        _ answer: Record, spelled spelling: String, label: String, about: String
    ) throws(PipelineError) -> Record {
        do {
            return try Record(
                spelling: spelling,
                kind: .person,
                pronunciations: answer.pronunciations.filter { said in
                    !said.ipa.isEmpty || said.written != nil
                },
                context: label,
                detail: about.isEmpty ? nil : about,
                reference: answer.reference
            )
        } catch {
            throw .mergeFailed(spelling: answer.spelling, reason: "\(error)")
        }
    }
}
