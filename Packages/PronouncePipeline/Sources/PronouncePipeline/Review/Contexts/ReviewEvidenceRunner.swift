import Foundation
import PronounceKit

/// Runs `review-evidence` (`05` §1, §4.2): joins what Wikipedia and Wiktionary say about each
/// description the AI wrote, and lists what is still to be asked of `contexts` and of `search`
/// (REQ-REV-8, REQ-REV-9, REQ-REV-11, REQ-REV-13).
internal struct ReviewEvidenceRunner {
    /// The repository's folder.
    internal let root: URL

    /// Orders entries by popularity, then by their place in the dictionary.
    ///
    /// - Parameter entries: The entries, in the dictionary's order.
    /// - Returns: The entries, most popular first.
    private static func mostPopularFirst(_ entries: [DescribedEntry]) -> [DescribedEntry] {
        entries.enumerated()
            .sorted { ($1.element.popularity, $0.offset) < ($0.element.popularity, $1.offset) }
            .map(\.element)
    }

    /// The lines asked again with the second round of evidence, where it says more than the first
    /// (REQ-REV-8, D-449).
    ///
    /// - Parameters:
    ///   - open: The entries whose descriptions are left open.
    ///   - answers: The accepted answers.
    ///   - evidence: The evidence.
    /// - Returns: The lines.
    private static func closerLines(
        about open: [DescribedEntry],
        besides answers: DescriptionAnswers,
        from evidence: DescriptionEvidence
    ) -> [ContextLine] {
        let closer = CloserEvidence(evidence: evidence)
        return open.filter { !answers.sawCloserEvidence(DescriptionKey($0)) }
            .compactMap { entry in
                let pieces = closer.pieces(for: entry)
                let before = evidence.pieces(for: entry, hidesShortDescription: false)
                guard !Set(pieces).isSubset(of: before) else {
                    return nil
                }
                return ContextLine(
                    question: DescriptionQuestion(entry),
                    evidence: pieces,
                    control: nil,
                    round: .closer
                )
            }
    }

    /// Writes the evidence, the definitions, and the lines to ask.
    ///
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when an input is missing or cannot be read, or a file cannot be
    ///   written.
    internal func run() async throws(PipelineError) -> [String] {
        let manifest = try Manifest.read(root: root)
        let dictionary = try await DescribedDictionary.read(root: root)
        let checked = Self.mostPopularFirst(dictionary.entries.filter(\.isFromAI))
        let controls = DescribedEntry.sourced(among: dictionary.entries)
        let extract = try RawFile.checked(
            PipelineConstants.wiktionary.rawValue, root: root, manifest: manifest)
        let words = Set((checked + controls).map(\.spelling) + dictionary.splitWords)
        let evidence = DescriptionEvidence(
            wikipedia: try WikipediaEvidence.read(root: root, manifest: manifest),
            wiktionary: try WiktionaryDefinitions.read(
                of: words, from: extract.url, path: extract.path)
        )
        let lines = checked.map { entry in
            ContextLine(
                question: DescriptionQuestion(entry),
                evidence: evidence.pieces(for: entry, hidesShortDescription: false),
                control: nil
            )
        }
        let hidden = ContextControls(evidence: evidence).lines(from: dictionary.entries)
        let defined = dictionary.splitWords
            .map { DefinedWord($0, from: evidence.wiktionary) }
            .filter { !$0.definitions.isEmpty }
        try write(lines, to: PipelineConstants.evidencePath)
        try write(defined, to: PipelineConstants.definitionsPath)
        try write(hidden, to: ReviewList.contexts.controlsPath)
        let answers = try DescriptionAnswers.read(
            folder: root.appendingPathComponent(PipelineConstants.reviewFolder),
            path: PipelineConstants.reviewFolder)
        let asked = zip(checked, lines).filter { answers.answer(for: DescriptionKey($0.0)) == nil }
        let open = checked.filter { answers.isLeftOpen(DescriptionKey($0)) }
        let again = Self.closerLines(about: open, besides: answers, from: evidence)
        let askedAgain = Set(again.map(\.question))
        let searched = open.filter { !askedAgain.contains(DescriptionQuestion($0)) }
        try write(asked.map(\.1) + again, to: ReviewList.contexts.questionsPath)
        try write(
            searched.map { SearchLine(question: DescriptionQuestion($0)) },
            to: ReviewList.search.questionsPath)
        return [
            "\(lines.count) descriptions, \(lines.count { !$0.evidence.isEmpty }) with evidence: "
                + PipelineConstants.evidencePath,
            "\(defined.count) of \(dictionary.splitWords.count) split words with definitions: "
                + PipelineConstants.definitionsPath,
            "to ask: \(asked.count) of contexts, \(again.count) again with more evidence, "
                + "\(searched.count) of search; hidden lines: "
                + "\(hidden.count { $0.control == .sourced }) sourced, "
                + "\(hidden.count { $0.control == .planted }) planted",
        ]
    }

    /// Writes values as JSON lines.
    ///
    /// - Parameters:
    ///   - values: The values.
    ///   - path: The file, from the repository's folder.
    /// - Throws: `PipelineError.writeFailed`.
    private func write(_ values: [some Encodable], to path: String) throws(PipelineError) {
        try SafeFile.write(
            Data(CategoryLines.text(of: values).utf8), to: root.appendingPathComponent(path))
    }
}
