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

    /// The builder that writes the file, whose check a test may replace.
    internal var builder = DictionaryBuilder()

    /// How many files of missing names go into a batch, or nil to merge every name with the rest,
    /// which gives the same dictionary and, with millions of them, needs more memory than the Mac
    /// has (REQ-DB-7, D-494).
    internal var filesPerBatch: Int? = RareNameBuild.filesPerBatch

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
        return try build(from: try importEverySource(manifest: manifest), manifest: manifest)
    }

    /// Merges what the sources gave, and writes the dictionary, the report, and what is left to
    /// ask.
    ///
    /// - Parameters:
    ///   - imported: What the sources gave.
    ///   - manifest: The manifest.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError`, as `run()` does.
    internal func build(from imported: ImportedSources, manifest: Manifest) throws(PipelineError)
        -> [String]
    {
        let importer = ImportRunner(root: root)
        let surnames = try importer.nameList(
            PipelineConstants.censusLastNames.rawValue, manifest: manifest)
        let givenNames = try importer.nameList(
            PipelineConstants.censusFirstNames.rawValue, manifest: manifest)
        var names = NameLists(surnames: surnames.names, givenNames: givenNames.names)
        let wordFile = try RawFile.read(
            PipelineConstants.wordFrequency.rawValue, root: root, manifest: manifest)
        let words = try WordFrequencyList.read(wordFile.bytes, file: wordFile.path)
        names.commonSpellings = CommonSpellings(words: words.words, rarities: words.rarities)
        let lists = try TestLists.read(words: words, root: root, manifest: manifest)
        let merger = try merger(
            names: names, wordRanks: words.ranks, imported: imported, manifest: manifest)
        let gathering = try RareNameGathering(
            root: root,
            merger: merger,
            records: imported.records,
            lists: lists,
            filesPerBatch: filesPerBatch
        )
        defer { gathering.remove() }
        let merged = try gathering.merged()
        var contents = DictionaryContents(
            dataVersion: manifest.dataVersion,
            sources: SourceRows.rows(of: manifest),
            entries: merged.entries,
            searchKeys: merged.searchKeys
        )
        contents.rareNames = gathering.url
        let report = BuildReport(
            dataVersion: manifest.dataVersion,
            sources: gathering.stats(imported.stats),
            nameLists: [
                Self.stats(of: surnames, code: PipelineConstants.censusLastNames),
                Self.stats(of: givenNames, code: PipelineConstants.censusFirstNames),
            ],
            merged: merged,
            disagreements: Disagreements(entries: merged.entries),
            coverage: CoverageTable(
                records: gathering.records, entries: merged.entries, rare: merged.rare.tested),
            lists: lists
        )
        return try install(contents, report: report)
    }

    /// Writes the dictionary, and with it the report and what is left to ask.
    ///
    /// - Parameters:
    ///   - contents: What the dictionary holds.
    ///   - report: The report, with the merge's result.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError`, as `run()` does.
    private func install(_ contents: DictionaryContents, report: BuildReport) throws(PipelineError)
        -> [String]
    {
        let merged = report.merged
        let target = root.appendingPathComponent(PipelineConstants.dictionaryPath)
        let size = try builder.build(contents, to: target) {
            () throws(PipelineError) in
            try write(report)
            try writeQuestions(of: merged)
            try ReviewFiles(root: root)
                .write(
                    merged.spellings,
                    natives: merged.natives,
                    proposals: merged.spellings.proposals + merged.descriptions.proposals)
        }
        return [
            "\(PipelineConstants.dictionaryPath): "
                + "\(merged.entries.count + merged.rare.names) entries, \(size) bytes, "
                + "data version \(contents.dataVersion)",
            "report: \(PipelineConstants.reportPath); disagreements: "
                + "\(PipelineConstants.disagreementsPath)",
        ]
    }

    /// The merge with everything `build` knows: the lists, the drop list, the places'
    /// populations, and the category step's answers and evidence.
    ///
    /// - Parameters:
    ///   - names: The Census name lists.
    ///   - wordRanks: The word-frequency ranks.
    ///   - imported: What the sources gave.
    ///   - manifest: The manifest.
    /// - Returns: The merge.
    /// - Throws: `PipelineError` when a listed file is missing, unreadable, or invalid.
    private func merger(
        names: NameLists, wordRanks: [String: Int], imported: ImportedSources, manifest: Manifest
    ) throws(PipelineError) -> Merger {
        var merger = Merger(
            names: names,
            wordRanks: wordRanks,
            personalNames: imported.personalNames,
            nameOrigins: imported.nameOrigins,
            drops: try DropList.read(root: root)
        )
        merger.reconstructedNames = imported.reconstructedNames
        merger.chineseNames = try ChineseNames.read(root: root)
        merger.placePopulations = try placePopulations(manifest: manifest)
        merger.categories = try CategoryAnswers.read(
            folder: root.appendingPathComponent(PipelineConstants.categoriesFolder),
            path: PipelineConstants.categoriesFolder)
        merger.senses = try SenseAnswers.read(
            folder: root.appendingPathComponent(PipelineConstants.reviewFolder),
            path: PipelineConstants.reviewFolder)
        merger.descriptions = try DescriptionAnswers.read(
            folder: root.appendingPathComponent(PipelineConstants.reviewFolder),
            path: PipelineConstants.reviewFolder)
        // REQ-REV-12: the review of every spelling.
        merger.reviewed = try ReviewInputs.read(
            folder: root.appendingPathComponent(PipelineConstants.reviewFolder),
            path: PipelineConstants.reviewFolder)
        merger.reviewed.definitions = try WordDefinitions.read(
            root.appendingPathComponent(PipelineConstants.definitionsPath),
            path: PipelineConstants.definitionsPath)
        let evaluationSet = root.appendingPathComponent(PipelineConstants.evaluationSetPath)
        if FileManager.default.fileExists(atPath: evaluationSet.path) {
            merger.evaluation = try EvaluationSet.read(root: root)
        }
        let chunks = try AcceptedChunks.read(root: root)
        merger.reviewed.worldNames = AddedNames(
            spellings: chunks.spellings(answeredBy: .worldNames))
        merger.evidence = try categoryEvidence(
            manifest: manifest, imported: imported, chunks: chunks)
        // D-495: the people of the direct calls, by name.
        let people = try DirectAnswers(list: .knownPeople, root: root).answeredNames()
        merger.evidence.knownPeople = Set(
            people.map { ExactText(SpellingKeys.mergeKey($0)) })
        try addPeople(to: &merger, manifest: manifest)
        return merger
    }

    /// Gives the merge what Wikidata says of the well-known people: how well known they are
    /// (D-525), and whom the app has under two spellings (D-523).
    ///
    /// - Parameters:
    ///   - merger: The merge.
    ///   - manifest: The manifest.
    /// - Throws: `PipelineError` when a listed file is missing, unreadable, or invalid.
    private func addPeople(to merger: inout Merger, manifest: Manifest) throws(PipelineError) {
        let code = PipelineConstants.wikidataKnown.rawValue
        guard manifest.sources.contains(where: { $0.code == code }) else {
            return
        }
        let known = try KnownPeople(root: root, manifest: manifest)
        merger.fame = known.fame
        merger.otherNamesOfPeople = known.otherKeys
        let table = try SamePeople.read(root: root)
        let names = Set(table.rows.map { ExactText($0.name) })
        let facts = known.people.map { (ExactText($0.name), $0) }.filter { names.contains($0.0) }
        merger.samePeople = SamePeopleStep(
            people: table, facts: Dictionary(facts) { first, _ in first })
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

    /// What the category step knows beyond the entries: Wiktionary's ordinary words, and what
    /// the list of each AI answer says of it (REQ-CAT-1, REQ-CAT-3).
    ///
    /// - Parameters:
    ///   - manifest: The manifest.
    ///   - imported: What the sources gave.
    ///   - chunks: The accepted AI answers.
    /// - Returns: The evidence.
    /// - Throws: `PipelineError` when a listed file cannot be read.
    private func categoryEvidence(
        manifest: Manifest, imported: ImportedSources, chunks: AcceptedChunks
    ) throws(PipelineError) -> CategoryEvidence {
        var facts: [String: BrandFact] = [:]
        let code = PipelineConstants.wikidataBrandFacts.rawValue
        if manifest.sources.contains(where: { $0.code == code }) {
            let file = try RawFile.read(code, root: root, manifest: manifest)
            facts = try BrandFacts.read(file.bytes, file: file.path)
        }
        var evidence = CategoryEvidence(
            ordinaryWords: imported.ordinaryWords,
            chunks: chunks,
            brands: facts
        )
        evidence.headwords = imported.headwords
        let universes = PipelineConstants.wikidataUniverses.rawValue
        if manifest.sources.contains(where: { $0.code == universes }) {
            // REQ-CAT-7: the well-known fictional names the dictionary has as something else.
            evidence.fictionalNames =
                try FictionalNames.read(root: root, manifest: manifest).known
        }
        return evidence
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
        var ordinaryWords: Set<ExactText> = []
        var headwords = HeadwordMeanings()
        var nameOrigins = NameOrigins.unknown
        var reconstructedNames: Set<ExactText> = []
        let importer = ImportRunner(root: root)
        var stats: [SourceStats] = []
        var records: [SourcedRecord] = []
        for source in manifest.sources where ImportRunner.hasImporter(source.code) {
            let result = try importer.importSource(source.code, manifest: manifest)
            personalNames.formUnion(result.personalNames)
            ordinaryWords.formUnion(result.ordinaryWords)
            if source.code == PipelineConstants.wiktionary.rawValue {
                headwords = result.headwords
                nameOrigins = result.nameOrigins
                reconstructedNames = result.reconstructedNames
            }
            stats.append(.figures(of: result, code: source.code))
            let code = SourceCode(rawValue: source.code)
            records += result.records.map { SourcedRecord(source: code, record: $0) }
            records += result.nativeNames.map { record in
                SourcedRecord(source: code, record: record, isNativeForm: true)
            }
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
        return ImportedSources(
            stats: stats,
            records: records,
            personalNames: personalNames,
            ordinaryWords: ordinaryWords,
            nameOrigins: nameOrigins,
            reconstructedNames: reconstructedNames,
            headwords: headwords
        )
    }

    /// Writes what the category pass and the review are still to be asked, and the lines of known
    /// answer to hide among them, to `data/out/` (REQ-CAT-3, REQ-CAT-6, REQ-REV-1, REQ-REV-2).
    ///
    /// - Parameter merged: The merge's result.
    /// - Throws: `PipelineError.writeFailed`.
    private func writeQuestions(of merged: MergeResult) throws(PipelineError) {
        try SafeFile.write(
            Data(CategoryLines.text(of: merged.questions).utf8),
            to: root.appendingPathComponent(PipelineConstants.uncategorizedPath))
        try SafeFile.write(
            Data(CategoryLines.text(of: merged.controls).utf8),
            to: root.appendingPathComponent(PipelineConstants.categoryControlsPath))
        try SafeFile.write(
            Data(
                CategoryLines.text(of: merged.review.questions.map(SenseControl.init(asking:))).utf8
            ),
            to: root.appendingPathComponent(PipelineConstants.sensesPath))
        try SafeFile.write(
            Data(CategoryLines.text(of: merged.review.controls).utf8),
            to: root.appendingPathComponent(PipelineConstants.senseControlsPath))
    }

    /// Writes the report, the full list of disagreements, and the changed spellings to `data/out/`
    /// (REQ-OUT-2, D-118, D-508).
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
        try SafeFile.write(
            Data(
                AccentChange.text(report.merged.accents + report.merged.rare.accents).utf8),
            to: root.appendingPathComponent(PipelineConstants.accentsPath))
    }
}
