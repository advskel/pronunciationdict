import Foundation
import PronounceKit
import PronounceStore

/// The merge of a build with the missing names of the direct calls: the lone ones in batches into a
/// file of their own, the others with everything else (D-494, REQ-DB-11).
internal struct RareNameGathering {
    /// The rows that the batches made, a file that stands only while the build runs.
    private let file: RareNameFile

    /// The merge of everything but the batches.
    private let merger: Merger

    /// What became of the names.
    private let outcome: RareNameBuild.Outcome

    /// Every record that is merged as one: the sources' and those of the names that are not lone.
    internal let records: [SourcedRecord]

    /// Where the rows are, for the dictionary's writer.
    internal var url: URL { file.url }

    /// Reads the names and merges the lone ones.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - merger: The merge, without the missing names.
    ///   - records: What the sources gave.
    ///   - lists: The report's test lists.
    ///   - filesPerBatch: The files of a batch, or nil for no batches.
    /// - Throws: `PipelineError` when a file cannot be read or written, or as the merge does.
    internal init(
        root: URL, merger: Merger, records: [SourcedRecord], lists: [TestList], filesPerBatch: Int?
    ) throws(PipelineError) {
        let names = try DirectNames(root: root)
        let native = Dictionary(grouping: records.filter(\.isNativeForm)) { form in
            SpellingKeys.searchKey(form.record.spelling)
        }
        let lone =
            filesPerBatch == nil
            ? LoneNames.nobody
            : try Self.loneNames(of: names, merger: merger, records: records, native: native)
        file = try Self.file(root: root)
        var prepared = merger
        prepared.struckOut = merger.reviewed.natives.struckOut(by: merger.reviewed.looks)
        let build = RareNameBuild(
            names: names,
            lone: lone,
            merger: prepared,
            natives: native.filter { key, _ in lone.contains(key: key) },
            asked: CoverageTable.asked(by: lists),
            filesPerBatch: filesPerBatch ?? RareNameBuild.filesPerBatch
        )
        do {
            outcome = try build.run(into: file)
        } catch {
            Self.remove(file.url)
            throw error
        }
        do {
            try file.close()
        } catch {
            throw .writeFailed(path: file.url.path, reason: "\(error)")
        }
        let givenBack = outcome.givenBack
        self.records =
            records.filter { sourced in
                let key = SpellingKeys.searchKey(sourced.record.spelling)
                return !sourced.isNativeForm || !lone.contains(key: key) || givenBack.contains(key)
            }
            + outcome.others.map { name in
                SourcedRecord(source: PipelineConstants.generated, record: name)
            }
        let others = outcome.others.map(\.spelling)
        prepared.reviewed.worldNames = prepared.reviewed.worldNames.written(as: others)
        prepared.reviewed.unreviewedKeys.formUnion(others.map(SpellingKeys.searchKey))
        self.merger = prepared
    }

    /// The names that nothing else touches.
    ///
    /// - Parameters:
    ///   - names: The answers.
    ///   - merger: The merge, whose lists name some.
    ///   - records: What the sources gave.
    ///   - native: The native forms among them, by search key.
    /// - Returns: The names.
    /// - Throws: `PipelineError.missingInput`.
    private static func loneNames(
        of names: DirectNames,
        merger: Merger,
        records: [SourcedRecord],
        native: [String: [SourcedRecord]]
    ) throws(PipelineError) -> LoneNames {
        let chinese = native.filter { _, forms in
            forms.flatMap(\.record.pronunciations).contains { sound in
                sound.language.languageSubtag == PipelineConstants.chineseLanguage
            }
        }
        // The table of same people finds a person by a further spelling, which is a key too.
        let further = merger.samePeople.people.rows.flatMap { [$0.name, $0.known] }
        // REQ-MRG-16: a whole name is found by the article's title without its parentheses. The
        // kind does not count, since a `topic` becomes a person only in the category step.
        let titled = records.map(\.record.context).filter { $0.contains("(") }
        let titles = titled.map(WikidataTable.bare)
        let listed =
            merger.drops.rows.map(\.spelling) + merger.chineseNames.spellings + further + titles
            + merger.spellingsOfPeople.asked.values
        return try LoneNames(
            of: names,
            taken: LoneNames.takenKeys(of: records, people: merger.evidence.knownPeople)
                .union(listed.map(SpellingKeys.searchKey)),
            chinese: Set(chinese.keys),
            lists: merger.names
        )
    }

    /// Makes the file of rows, in place of one that a build left behind.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The file, empty.
    /// - Throws: `PipelineError.writeFailed`.
    private static func file(root: URL) throws(PipelineError) -> RareNameFile {
        let place = root.appendingPathComponent(PipelineConstants.rareNamesPath)
        remove(place)
        do {
            try FileManager.default.createDirectory(
                at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
            return try RareNameFile(creating: place)
        } catch {
            throw .writeFailed(path: place.path, reason: "\(error)")
        }
    }

    /// Removes a file, if it is there.
    ///
    /// - Parameter url: The file.
    private static func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }

    /// Merges everything that is not in the file.
    ///
    /// - Returns: The merge's result, with the figures of the batches.
    /// - Throws: `PipelineError`, as the merge does.
    internal func merged() throws(PipelineError) -> MergeResult {
        var merged = try merger.merge(records)
        merged.rare = outcome.totals
        return merged
    }

    /// The sources' figures with the names read here, which count as the AI answers'.
    ///
    /// - Parameter stats: The figures of the imports.
    /// - Returns: The figures, in the same order.
    internal func stats(_ stats: [SourceStats]) -> [SourceStats] {
        stats.map { source in
            guard source.code == PipelineConstants.generated.rawValue else {
                return source
            }
            return SourceStats(
                code: source.code,
                rowsRead: source.rowsRead + outcome.rowsRead,
                recordsWritten: source.recordsWritten + outcome.rowsRead - outcome.rejects.count,
                rejects: source.rejects + outcome.rejects,
                nullsSkipped: source.nullsSkipped
            )
        }
    }

    /// Removes the file, once the dictionary is written.
    internal func remove() {
        Self.remove(file.url)
    }
}
