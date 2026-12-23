import Foundation
import PronounceKit
import PronounceStore

/// Runs `compare`: measures the last build against the owner's private references (`05` §1, `08`
/// §3, REQ-EVAL-7, D-434, D-445, D-446).
///
/// It works offline (REQ-PIPE-1) and changes no entry. Totals are printed; words go only into the
/// private folder.
internal struct CompareRunner {
    /// The first line of the file of words both references say otherwise.
    private static let bothDifferHeader = [
        "spelling", "popularity", "ours", "first", "second", "references agree",
    ]
    .joined(separator: "\t")

    /// The repository's folder.
    internal let root: URL

    /// The private folder.
    internal let reference: URL

    /// The run's date, YYYY-MM-DD, which names its folder of results.
    internal let date: String

    /// The dictionary to read, by default the last build.
    internal var dictionary: URL?

    /// A tab-separated file's text.
    ///
    /// - Parameters:
    ///   - header: Its first line.
    ///   - lines: The others.
    /// - Returns: The text, each line ended.
    private static func file(header: String, lines: [String]) -> String {
        ([header] + lines).joined(separator: "\n") + "\n"
    }

    /// Measures, writes the words into the private folder, and looks for lines of the references
    /// in the repository.
    ///
    /// - Parameter saves: Whether to keep the totals in `data/eval/results/<date>/`.
    /// - Returns: The lines to print: the report, then what was written.
    /// - Throws: `PipelineError` when an input is missing or unreadable, the folder is refused, a
    ///   file cannot be written, or a tracked file holds a line of a reference.
    internal func run(saves: Bool) async throws(PipelineError) -> [String] {
        let folder = try ReferenceFolder(url: reference, root: root)
        let references = try folder.references()
        let url = dictionary ?? root.appendingPathComponent(PipelineConstants.dictionaryPath)
        let reader: DictionaryReader
        let keys: [SearchKeyRow]
        do {
            reader = try DictionaryReader(url: url)
            keys = try await reader.searchKeys()
        } catch {
            throw .unreadableFile(file: url.path, reason: "\(error)")
        }
        let popularity = Dictionary(uniqueKeysWithValues: keys.map { ($0.key, $0.popularity) })
        let comparison = ReferenceComparison(dictionary: reader, popularity: popularity)
        var outcomes: [ReferencePlace: [RowOutcome]] = [:]
        for (place, file) in references {
            outcomes[place] = try await comparison.outcomes(of: file.rows)
        }
        let missing = try await missingHeadwords(
            references: references.mapValues(\.rows), keys: keys, dictionary: url)
        let findings = ReferenceFindings(
            dataVersion: reader.facts.dataVersion,
            outcomes: outcomes,
            headwords: missing.counts
        )
        let report = ReferenceReport.markdown(findings, date: date)
        var output = [report, try write(findings.shared, missing, to: folder)]
        if saves {
            let path =
                "\(PipelineConstants.evaluationResultsFolder)/\(date)/"
                + PipelineConstants.referenceReportFile
            try SafeFile.write(Data(report.utf8), to: root.appendingPathComponent(path))
            output.append("Wrote \(path).")
        }
        output.append(try checkRepository(lines: references.values.map(\.lines)))
        return output
    }

    /// Writes the words into the private folder: those both references say otherwise than any
    /// sound we show, and the headwords the dictionary lacks.
    ///
    /// - Parameters:
    ///   - shared: The words both references have, most popular first.
    ///   - missing: The headwords.
    ///   - folder: The private folder.
    /// - Returns: The line to print, counts only.
    /// - Throws: `PipelineError.writeFailed` when a file cannot be written.
    private func write(
        _ shared: [SharedWord], _ missing: MissingHeadwords, to folder: ReferenceFolder
    ) throws(PipelineError) -> String {
        let doubtful = shared.filter(\.bothDifferFromAll)
        try folder.write(
            Self.file(header: Self.bothDifferHeader, lines: doubtful.map(\.line)),
            to: PipelineConstants.bothDifferFile)
        try folder.write(
            Self.file(header: MissingHeadword.header, lines: missing.lines.map(\.text)),
            to: PipelineConstants.headwordsFile)
        try folder.write(
            Self.file(header: MissingHeadword.header, lines: missing.corrected.map(\.text)),
            to: PipelineConstants.correctedHeadwordsFile)
        return "Wrote \(doubtful.count) words to \(PipelineConstants.bothDifferFile) and "
            + "\(missing.lines.count) to \(PipelineConstants.headwordsFile) in the private "
            + "folder, and \(missing.corrected.count) that the lookup corrects to another word "
            + "to \(PipelineConstants.correctedHeadwordsFile)."
    }

    /// Lists the headwords the dictionary lacks (REQ-GEN-1, D-446).
    ///
    /// - Parameters:
    ///   - references: Each reference's rows.
    ///   - keys: The dictionary's search keys, in order.
    ///   - dictionary: The dictionary.
    /// - Returns: The headwords.
    /// - Throws: `PipelineError` when an input is missing or unreadable.
    private func missingHeadwords(
        references: [ReferencePlace: [ReferenceRow]], keys: [SearchKeyRow], dictionary: URL
    ) async throws(PipelineError) -> MissingHeadwords {
        let manifest = try Manifest.read(root: root)
        let accepted = try AcceptedChunks.read(root: root).answeredKeys
        let frequency = try RawFile.read(
            PipelineConstants.wordFrequency.rawValue, root: root, manifest: manifest)
        let candidates = MissingHeadwords.candidates(
            words: try WordFrequencyList.read(frequency.bytes, file: frequency.path).words,
            references: references,
            known: accepted.union(keys.map(\.key))
        )
        let extract = try RawFile.checked(
            PipelineConstants.wiktionary.rawValue, root: root, manifest: manifest)
        let headwords = try WiktionaryHeadword.read(
            GzipLineStream(url: extract.url, path: extract.path), keys: Set(candidates.keys))
        // As `gaps` reads it: an AI-only entry builds no form and is no known word (D-351).
        let snapshot = try await DictionarySnapshot.read(
            url: dictionary, answered: accepted, exampleKeys: [])
        return try await MissingHeadwords.list(
            candidates: candidates, headwords: headwords, snapshot: snapshot, rows: keys)
    }

    /// Checks that no tracked file holds a line of a reference (D-434, `09` §2).
    ///
    /// - Parameter lines: Each reference's lines.
    /// - Returns: The line to print.
    /// - Throws: `PipelineError.referenceRefused` naming the files that hold one.
    private func checkRepository(lines: [Set<String>]) throws(PipelineError) -> String {
        let all = lines.reduce(into: Set<String>()) { $0.formUnion($1) }
        let leaks = try RepositoryLeaks.find(all, in: root)
        guard leaks.found.isEmpty else {
            let files = leaks.found.sorted { $0.key.precedesInCodePoints($1.key) }
                .map { "\($0.key) (\($0.value))" }
            throw .referenceRefused(
                "Tracked files hold lines of a private reference: "
                    + files.joined(separator: ", ") + " (REQ-EVAL-7).")
        }
        return "No line of a reference stands in the \(leaks.files) tracked files."
    }
}
