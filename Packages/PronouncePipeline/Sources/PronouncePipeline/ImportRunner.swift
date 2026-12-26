import Foundation
import PronounceKit

/// Runs `import <source>` (`05` §1): reads the source's file from its own folder under
/// `data/raw/` (REQ-IMP-3), writes its records to `data/work/<source>.jsonl` and its rejected rows
/// to a log beside them (REQ-IMP-2).
///
/// For a name list it reads the list and writes only its log; the word frequency list and the
/// report's test lists are read and checked, and nothing is written (R1-38).
///
/// It works offline, from `data/raw/` and the manifest in git (REQ-PIPE-1).
internal struct ImportRunner {
    /// What `import` says of a list only `gaps` reads (D-386, D-389).
    private static let gapsOnly =
        "It is a list, not a source: only `gaps` reads it, to choose what to generate "
        + "(D-386, D-389), so nothing is imported."

    /// Said of a list that only the direct calls and their answers use (D-494, D-495).
    private static let directOnly =
        "It is a list, not a source: `list-names` reads it to choose what to ask, and nothing is "
        + "imported."

    /// The report's test lists, which only the coverage table reads (D-116).
    private static let testListCodes = [
        PipelineConstants.testSurnames, PipelineConstants.testGivenNames,
        PipelineConstants.testCities,
    ]

    /// The repository's folder.
    internal let root: URL

    /// The importer of each pronunciation source built so far.
    ///
    /// - Parameter code: The source's code.
    /// - Returns: Its importer, or nil when it has none.
    internal static func importer(for code: String) -> (any SourceImporter)? {
        switch SourceCode(rawValue: code) {
        case PipelineConstants.cmudict:
            CMUdictImporter()

        case PipelineConstants.amepd:
            AmEPDImporter()

        case PipelineConstants.misakiGold:
            MisakiImporter(isGold: true)

        case PipelineConstants.misakiSilver:
            MisakiImporter(isGold: false)

        case PipelineConstants.sayHow:
            SayHowImporter()

        case PipelineConstants.voa:
            VOAImporter()

        case PipelineConstants.moby:
            MobyImporter()

        default:
            nil
        }
    }

    /// Whether a source has an importer: one of `importer(for:)`, Wiktionary or Wikipedia,
    /// which read their files as streams (D-139, D-155), or the AI answers, kept in git (D-323).
    ///
    /// - Parameter code: The source's code.
    /// - Returns: True when `import` and `build` import it.
    internal static func hasImporter(_ code: String) -> Bool {
        importer(for: code) != nil
            || [
                PipelineConstants.wiktionary, PipelineConstants.wikipedia,
                PipelineConstants.generated, PipelineConstants.wikidata,
            ]
            .contains(SourceCode(rawValue: code))
    }

    /// Whether a source gets the list of A-6's check (D-88): Misaki's two dictionaries.
    ///
    /// - Parameter code: The source's code.
    /// - Returns: True for Misaki.
    private static func hasFlapCheck(_ code: String) -> Bool {
        [PipelineConstants.misakiGold, PipelineConstants.misakiSilver]
            .contains(SourceCode(rawValue: code))
    }

    /// Reads one of the lists only `gaps` reads, the drugs, the brands, or a list of D-389, and
    /// says so (D-386, D-389).
    ///
    /// - Parameters:
    ///   - code: The source's code.
    ///   - manifest: The manifest.
    /// - Returns: The lines to print, none when the code is no such list's.
    /// - Throws: `PipelineError` when the list's file is missing, unreadable, or not the
    ///   manifest's.
    private func gapsListLines(_ code: String, manifest: Manifest) throws(PipelineError)
        -> [String]
    {
        switch SourceCode(rawValue: code) {
        case PipelineConstants.drugsAtFDA:
            let file = try RawFile.read(code, root: root, manifest: manifest)
            let words = try DrugList.read(file.bytes, file: file.path).words
            return ["\(code): \(words.count) drug words read. \(Self.gapsOnly)"]

        case PipelineConstants.wikidataBrands:
            let file = try RawFile.read(code, root: root, manifest: manifest)
            let brands = try BrandList.read(file.bytes, file: file.path).brands
            return ["\(code): \(brands.count) brands read. \(Self.gapsOnly)"]

        case PipelineConstants.wikidataUSFeatures:
            // D-389: the US features, read as `gaps` reads them.
            let file = try RawFile.read(code, root: root, manifest: manifest)
            let features = try FeatureList.read(file.bytes, file: file.path).features
            return ["\(code): \(features.count) features read. \(Self.gapsOnly)"]

        case PipelineConstants.wikidataFood, PipelineConstants.wikidataFiction,
            PipelineConstants.wikidataNames:
            // D-389: the food, the fiction, or the names, read as `gaps` reads them.
            let file = try RawFile.read(code, root: root, manifest: manifest)
            let endings =
                SourceCode(rawValue: code) == PipelineConstants.wikidataFood
                ? PipelineConstants.foodDroppedEndings : []
            let labels = try LabelList.read(file.bytes, file: file.path, droppingEndings: endings)
            return ["\(code): \(labels.labels.count) labels read. \(Self.gapsOnly)"]

        case PipelineConstants.wikidataPeople:
            // D-470: people's names, read as `gaps` reads them.
            let lines = try ListSource(root: root, headwords: .empty).lines(of: .worldNames)
            return ["\(code): \(lines.count) names read. \(Self.gapsOnly)"]

        case PipelineConstants.wikidataKnown:
            let people = try KnownPeople(root: root, manifest: manifest).people
            return ["\(code): \(people.count) people read. \(Self.directOnly)"]

        case PipelineConstants.wikidataEveryone, PipelineConstants.openAlex:
            let file = try RawFile.checked(code, root: root, manifest: manifest)
            let names = try NameTally(url: file.url, path: file.path).counts
            return ["\(code): \(names.count) names read. \(Self.directOnly)"]

        case PipelineConstants.jmnedict:
            let file = try RawFile.checked(code, root: root, manifest: manifest)
            let names = try JapaneseNames(url: file.url, path: file.path).characters
            return ["\(code): \(names.count) names read. \(Self.directOnly)"]

        default:
            return []
        }
    }

    /// Imports one source, reads one name list, or checks one of the other lists.
    ///
    /// - Parameter code: The source's code, as the manifest has it.
    /// - Returns: The lines to print: what was read, written, and rejected.
    /// - Throws: `PipelineError` when the source is unknown or has no importer, its file is
    ///   missing, unreadable, or not the manifest's, or an output cannot be written.
    internal func run(_ code: String) throws(PipelineError) -> [String] {
        let manifest = try Manifest.read(root: root)
        let work = "\(PipelineConstants.workFolder)/\(code)"
        if SourceCode(rawValue: code) == PipelineConstants.wordFrequency {
            return try wordFrequencyLines(manifest: manifest)
        }
        if SourceCode(rawValue: code) == PipelineConstants.usPlaces {
            // D-315: only `gaps` reads the list of US places.
            let file = try RawFile.read(code, root: root, manifest: manifest)
            let places = try PlaceList.read(file.bytes, file: file.path).places
            return [
                "\(code): \(places.count) places read. It is a list, not a source: only `gaps` "
                    + "reads it, to choose what to generate (D-315), so nothing is imported."
            ]
        }
        let listLines = try gapsListLines(code, manifest: manifest)
        if !listLines.isEmpty {
            return listLines
        }
        if Self.testListCodes.contains(SourceCode(rawValue: code)) {
            return try testListLines(code, manifest: manifest)
        }
        let isList = [PipelineConstants.censusLastNames, PipelineConstants.censusFirstNames]
            .contains(SourceCode(rawValue: code))
        guard isList else {
            let result = try importSource(code, manifest: manifest)
            let written = result.records.count + result.nativeNames.count
            var lines = [
                "\(code): \(result.rowsRead) rows read, \(written) records written "
                    + "(\(work).\(PipelineConstants.recordsExtension)), "
                    + "\(result.rejects.count) rows rejected or skipped "
                    + "(\(work)\(PipelineConstants.rejectsSuffix))"
            ]
            if result.nullsSkipped > 0 {
                // `05` §3, R1-37: the null values Misaki's rules skip are counted.
                lines.append("\(code): \(result.nullsSkipped) null values skipped")
            }
            if Self.hasFlapCheck(code) {
                lines.append(
                    "A-6: \(result.flapsWithoutT.count) values have a flap and no t in the "
                        + "spelling (\(work)\(PipelineConstants.flapCheckSuffix))")
            }
            return lines
        }
        let list = try nameList(code, manifest: manifest)
        try writeLog(list.rejects, to: work + PipelineConstants.rejectsSuffix)
        return [
            "\(code): \(list.names.count) names read, \(list.rejects.count) rows rejected "
                + "(\(work)\(PipelineConstants.rejectsSuffix))"
        ]
    }

    /// Reads the word frequency list, which `build` reads for popularity and has nothing to
    /// import (D-115, R1-38).
    ///
    /// - Parameter manifest: The manifest.
    /// - Returns: The line to print.
    /// - Throws: `PipelineError` when the file is missing, unreadable, or not the manifest's.
    private func wordFrequencyLines(manifest: Manifest) throws(PipelineError) -> [String] {
        let code = PipelineConstants.wordFrequency.rawValue
        let file = try RawFile.read(code, root: root, manifest: manifest)
        let list = try WordFrequencyList.read(file.bytes, file: file.path)
        return [
            "\(code): \(list.words.count) words read. It is a list, not a source: `build` reads "
                + "it for the popularity of words (D-115), so nothing is imported."
        ]
    }

    /// Reads one of the report's test lists, which only the coverage table uses and which has
    /// nothing to import (D-116, R1-38).
    ///
    /// - Parameters:
    ///   - code: The list's code.
    ///   - manifest: The manifest.
    /// - Returns: The line to print.
    /// - Throws: `PipelineError` when the file is missing, unreadable, or not the manifest's.
    private func testListLines(_ code: String, manifest: Manifest) throws(PipelineError)
        -> [String]
    {
        let file = try RawFile.read(code, root: root, manifest: manifest)
        guard let text = String(data: file.bytes, encoding: .utf8) else {
            throw .unreadableFile(file: file.path, reason: "not UTF-8")
        }
        let table = try CSVTable(text, file: file.path)
        return [
            "\(code): \(table.rows.count) rows read. It is a test list, not a source: `build` "
                + "reads it only for the report's coverage table (D-116), so nothing is imported."
        ]
    }

    /// Imports one pronunciation source: reads its file, writes its records, its log of rejected
    /// rows, and for Misaki the list of A-6's check, and returns what the importer made.
    ///
    /// - Parameters:
    ///   - code: The source's code.
    ///   - manifest: The manifest.
    /// - Returns: The importer's result.
    /// - Throws: `PipelineError` when the source is unknown or has no importer, its file is
    ///   missing or unreadable, or an output cannot be written.
    internal func importSource(_ code: String, manifest: Manifest) throws(PipelineError)
        -> ImportResult
    {
        _ = try manifest.source(code)
        let work = "\(PipelineConstants.workFolder)/\(code)"
        let result: ImportResult
        if SourceCode(rawValue: code) == PipelineConstants.wiktionary {
            // D-139: the extract is read as a stream, never whole.
            let file = try RawFile.checked(code, root: root, manifest: manifest)
            result = try WiktionaryImporter().importRows(at: file.url, file: file.path)
            // D-470: the names that `gaps` reads.
            let names = result.latinNames.map(\.text)
                .sorted { $0.precedesInCodePoints($1) }
            try SafeFile.write(
                Data(names.map { $0 + "\n" }.joined().utf8), to: url(PipelineConstants.namesPath))
        } else if SourceCode(rawValue: code) == PipelineConstants.generated {
            // D-323: the accepted chunks in git, with no file to fetch (REQ-SRC-1).
            result = try GeneratedImporter.importChunks(root: root)
        } else if SourceCode(rawValue: code) == PipelineConstants.wikidata {
            // D-475: native spellings, from several answers.
            result = try WikidataImporter.importAnswers(root: root, manifest: manifest)
        } else if SourceCode(rawValue: code) == PipelineConstants.wikipedia {
            // D-155: the snapshot is read as a stream, one response a line.
            let file = try RawFile.checked(code, root: root, manifest: manifest)
            result = try WikipediaImporter().importRows(at: file.url, file: file.path)
        } else {
            guard let importer = Self.importer(for: code) else {
                throw .noImporter(code)
            }
            let file = try RawFile.read(code, root: root, manifest: manifest)
            result = try importer.importRows(from: file.bytes, file: file.path)
        }
        let records = "\(work).\(PipelineConstants.recordsExtension)"
        try SafeFile.write(
            Data(RecordFile.write(result.records + result.nativeNames).utf8), to: url(records))
        try writeLog(result.rejects, to: work + PipelineConstants.rejectsSuffix)
        if Self.hasFlapCheck(code) {
            let text = result.flapsWithoutT.map { $0 + "\n" }.joined()
            try SafeFile.write(Data(text.utf8), to: url(work + PipelineConstants.flapCheckSuffix))
        }
        return result
    }

    /// Reads a Census name list from its workbook (D-96).
    ///
    /// - Parameters:
    ///   - code: The list's code.
    ///   - manifest: The manifest.
    /// - Returns: The list.
    /// - Throws: `PipelineError` when the file is missing or unreadable.
    internal func nameList(_ code: String, manifest: Manifest) throws(PipelineError) -> NameList {
        let file = try RawFile.read(code, root: root, manifest: manifest)
        return try NameList(rows: Workbook.rows(of: file.bytes, file: file.path), file: file.path)
    }

    /// Resolves a path from the repository's folder.
    ///
    /// - Parameter path: The path.
    /// - Returns: The file's address.
    private func url(_ path: String) -> URL {
        root.appendingPathComponent(path)
    }

    /// Writes a log of rejected rows, with a header line.
    ///
    /// - Parameters:
    ///   - rejects: The rows.
    ///   - path: The log's path from the repository's folder.
    /// - Throws: `PipelineError.writeFailed`.
    private func writeLog(_ rejects: [RejectedRow], to path: String) throws(PipelineError) {
        let lines = [RejectedRow.logHeader] + rejects.map(\.logLine)
        try SafeFile.write(Data(lines.map { $0 + "\n" }.joined().utf8), to: url(path))
    }
}
