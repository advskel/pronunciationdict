import Foundation
import PronounceKit
import PronounceStore

/// Runs `fixture` (`05` §1): builds the fixture dictionary from the fixture's records, lists,
/// drop list, category answers, and manifest, all in `data/fixtures/` (D-119, D-123, D-188,
/// REQ-CAT-2), through the same merge and checked write as `build`.
internal struct FixtureRunner {
    /// The fixture's folder.
    internal let folder: URL

    /// Builds the fixture dictionary.
    ///
    /// - Parameter output: Where to write it.
    /// - Returns: The number of entries.
    /// - Throws: `PipelineError` when an input is missing or invalid, the merge fails, or the
    ///   built file fails its check.
    internal func build(to output: URL) throws(PipelineError) -> Int {
        // R1-54: a missing manifest is named from the repository's root, as every other file is.
        let manifest = try Manifest.read(Data(text(PipelineConstants.fixtureManifest).utf8))
        var records: [SourcedRecord] = []
        for source in manifest.sources {
            let code = SourceCode(rawValue: source.code)
            // REQ-MRG-14: the pinyin table has no records.
            guard PipelineConstants.sourceProfiles[code] != nil, code != PipelineConstants.pinyin
            else {
                continue
            }
            let name = "\(source.code).\(PipelineConstants.recordsExtension)"
            let read = try RecordFileReader.records(
                from: text(name),
                file: name,
                isFromOverrideList: code == PipelineConstants.override
            )
            // D-475: Wikidata's records hold native forms alone.
            records += read.map { record in
                SourcedRecord(
                    source: code, record: record, isNativeForm: code == PipelineConstants.wikidata)
            }
        }
        let names = NameLists(
            surnames: try list(PipelineConstants.censusLastNames.rawValue),
            givenNames: try list(PipelineConstants.censusFirstNames.rawValue))
        let wordRanks = WordFrequencyList.ranks(
            of: try list(PipelineConstants.wordFrequency.rawValue))
        // D-123, D-206: the fixture passes no personal names; a unit test covers them.
        let drops = try DropList.read(
            text(PipelineConstants.fixtureDropList),
            file: "\(PipelineConstants.fixturesFolder)/\(PipelineConstants.fixtureDropList)")
        var merger = Merger(names: names, wordRanks: wordRanks, drops: drops)
        merger.chineseNames = try ChineseNames.read(
            text(PipelineConstants.fixtureChineseList),
            file: "\(PipelineConstants.fixturesFolder)/\(PipelineConstants.fixtureChineseList)")
        // REQ-CAT-2: the fixture's own answers of the category pass.
        merger.categories = try CategoryAnswers.read(
            folder: folder.appendingPathComponent(PipelineConstants.fixtureCategories),
            path: "\(PipelineConstants.fixturesFolder)/\(PipelineConstants.fixtureCategories)")
        // REQ-REV-3: and of the review.
        merger.senses = try SenseAnswers.read(
            folder: folder.appendingPathComponent(PipelineConstants.fixtureReview),
            path: "\(PipelineConstants.fixturesFolder)/\(PipelineConstants.fixtureReview)")
        merger.reviewed = try ReviewInputs.read(
            folder: folder.appendingPathComponent(PipelineConstants.fixtureReview),
            path: "\(PipelineConstants.fixturesFolder)/\(PipelineConstants.fixtureReview)")
        let merged = try merger.merge(records)
        let contents = DictionaryContents(
            dataVersion: manifest.dataVersion,
            sources: SourceRows.rows(of: manifest),
            entries: merged.entries,
            searchKeys: merged.searchKeys
        )
        _ = try DictionaryBuilder()
            .build(contents, to: output)
        return merged.entries.count
    }

    /// Reads one of the fixture's ranked lists (D-119).
    ///
    /// - Parameter code: The manifest code of the list it stands in for.
    /// - Returns: Its spellings with their ranks.
    /// - Throws: `PipelineError` when it is missing or unreadable.
    private func list(_ code: String) throws(PipelineError) -> [NameListEntry] {
        let name = "\(code).\(PipelineConstants.rankedListExtension)"
        return try RankedListFile.read(text(name), file: name)
    }

    /// Reads a file of the fixture's folder as text.
    ///
    /// - Parameter name: The file's name.
    /// - Returns: Its text.
    /// - Throws: `PipelineError.missingInput` when it is missing or not UTF-8.
    private func text(_ name: String) throws(PipelineError) -> String {
        let url = folder.appendingPathComponent(name)
        guard let data = FileManager.default.contents(atPath: url.path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput("\(PipelineConstants.fixturesFolder)/\(name)")
        }
        return text
    }
}
