import Foundation
import PronounceKit
import PronounceStore

/// Runs `build` (`05` §1): imports every source, merges, writes the dictionary through the
/// checked, safe write of REQ-OUT-1, and writes the report (REQ-OUT-2, REQ-OUT-3).
///
/// It works offline, from `data/raw/`, the override list, the drop list, and the manifest
/// (REQ-PIPE-1).
internal struct BuildRunner {
    /// The repository's folder.
    internal let root: URL

    /// The largest dictionary file the check accepts (P-DEV-5).
    internal var sizeLimit = PipelineConstants.largestDictionary

    /// What a name list gave, for the report: its rows, its names, and the rows that could not
    /// be read (REQ-IMP-2, R1-51).
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - code: Its manifest code.
    /// - Returns: The list's figures.
    private static func stats(of list: NameList, code: SourceCode) -> SourceStats {
        SourceStats(
            code: code.rawValue,
            rowsRead: list.names.count + list.rejects.count,
            recordsWritten: list.names.count,
            rejects: list.rejects,
            nullsSkipped: 0
        )
    }

    /// Builds the dictionary and the report.
    ///
    /// The report is written once the new dictionary has passed its check and before it is
    /// moved into place, the last step, so that a report that cannot be written leaves the old
    /// dictionary where it was (REQ-PIPE-3, R1-48).
    ///
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when an input is missing or unreadable, an override line or a
    ///   row of the drop list is invalid or matches nothing, the merge fails, the built file
    ///   fails its check, or the report cannot be written; the old dictionary is then left in
    ///   place.
    internal func run() throws(PipelineError) -> [String] {
        let manifest = try Manifest.read(root: root)
        let imported = try importEverySource(manifest: manifest)
        let importer = ImportRunner(root: root)
        let surnames = try importer.nameList(
            PipelineConstants.censusLastNames.rawValue, manifest: manifest)
        let givenNames = try importer.nameList(
            PipelineConstants.censusFirstNames.rawValue, manifest: manifest)
        let names = NameLists(surnames: surnames.names, givenNames: givenNames.names)
        let wordFile = try RawFile.read(
            PipelineConstants.wordFrequency.rawValue, root: root, manifest: manifest)
        let words = try WordFrequencyList.read(wordFile.bytes, file: wordFile.path)
        let lists = try TestLists.read(words: words, root: root, manifest: manifest)
        var merger = Merger(
            names: names,
            wordRanks: words.ranks,
            personalNames: imported.personalNames,
            drops: try DropList.read(root: root)
        )
        merger.placePopulations = try placePopulations(manifest: manifest)
        let merged = try merger.merge(imported.records)
        let contents = DictionaryContents(
            dataVersion: manifest.dataVersion,
            sources: SourceRows.rows(of: manifest),
            entries: merged.entries,
            searchKeys: merged.searchKeys
        )
        let report = BuildReport(
            dataVersion: manifest.dataVersion,
            sources: imported.stats,
            nameLists: [
                Self.stats(of: surnames, code: PipelineConstants.censusLastNames),
                Self.stats(of: givenNames, code: PipelineConstants.censusFirstNames),
            ],
            merged: merged,
            disagreements: Disagreements(entries: merged.entries),
            coverage: CoverageTable(records: imported.records, entries: merged.entries),
            lists: lists
        )
        let target = root.appendingPathComponent(PipelineConstants.dictionaryPath)
        let size = try DictionaryBuilder(sizeLimit: sizeLimit).build(contents, to: target) {
            () throws(PipelineError) in
            try write(report)
        }
        return [
            "\(PipelineConstants.dictionaryPath): \(merged.entries.count) entries, "
                + "\(size) bytes, data version \(manifest.dataVersion)",
            "report: \(PipelineConstants.reportPath); disagreements: "
                + "\(PipelineConstants.disagreementsPath)",
        ]
    }

    /// The population of each place of the Census list, by its context, "<Name>, <State>",
    /// which orders places of one spelling (D-362).
    ///
    /// - Parameter manifest: The manifest.
    /// - Returns: The populations; none when the manifest lists no places.
    /// - Throws: `PipelineError` when the listed file is missing, unreadable, or not the
    ///   manifest's.
    private func placePopulations(manifest: Manifest) throws(PipelineError) -> [ExactText: Int] {
        let code = PipelineConstants.usPlaces.rawValue
        guard manifest.sources.contains(where: { $0.code == code }) else {
            return [:]
        }
        let file = try RawFile.read(code, root: root, manifest: manifest)
        return Merger.populations(of: try PlaceList.read(file.bytes, file: file.path).places)
    }

    /// Imports every pronunciation source of the manifest that has an importer, then the override
    /// list.
    ///
    /// - Parameter manifest: The manifest.
    /// - Returns: What each source gave, every record with its source, and the spellings
    ///   Wiktionary gives as given names or surnames (D-144).
    /// - Throws: `PipelineError` when a source cannot be imported or an override line is invalid.
    private func importEverySource(manifest: Manifest) throws(PipelineError) -> ImportedSources {
        var personalNames: Set<String> = []
        let importer = ImportRunner(root: root)
        var stats: [SourceStats] = []
        var records: [SourcedRecord] = []
        for source in manifest.sources where ImportRunner.hasImporter(source.code) {
            let result = try importer.importSource(source.code, manifest: manifest)
            personalNames.formUnion(result.personalNames)
            var sourceStats = SourceStats(
                code: source.code,
                rowsRead: result.rowsRead,
                recordsWritten: result.records.count,
                rejects: result.rejects,
                nullsSkipped: result.nullsSkipped
            )
            sourceStats.infoboxes = result.infoboxes
            stats.append(sourceStats)
            let code = SourceCode(rawValue: source.code)
            records += result.records.map { SourcedRecord(source: code, record: $0) }
        }
        let overrides = try OverrideImporter.records(root: root)
        stats.append(
            SourceStats(
                code: PipelineConstants.override.rawValue,
                rowsRead: overrides.count,
                recordsWritten: overrides.count,
                rejects: [],
                nullsSkipped: 0
            ))
        records += overrides.map { SourcedRecord(source: PipelineConstants.override, record: $0) }
        return ImportedSources(stats: stats, records: records, personalNames: personalNames)
    }

    /// Writes the report and the full list of disagreements to `data/out/` (REQ-OUT-2, D-118).
    ///
    /// - Parameter report: The report.
    /// - Throws: `PipelineError.writeFailed`.
    private func write(_ report: BuildReport) throws(PipelineError) {
        try SafeFile.write(
            Data(report.markdown.utf8),
            to: root.appendingPathComponent(PipelineConstants.reportPath))
        let lines = report.disagreements.items.map { Disagreements.line($0) + "\n" }
        try SafeFile.write(
            Data(lines.joined().utf8),
            to: root.appendingPathComponent(PipelineConstants.disagreementsPath))
    }
}
