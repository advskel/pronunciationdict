import Foundation
import PronounceKit

/// Runs `import <source>` (`05` §1): reads the source's file from its own folder under
/// `data/raw/` (REQ-IMP-3), writes its records to `data/work/<source>.jsonl` and its rejected rows
/// to a log beside them (REQ-IMP-2), and, for a name list, reads the list and writes only its log.
///
/// It works offline, from `data/raw/` and the manifest in git (REQ-PIPE-1).
internal struct ImportRunner {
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

        default:
            nil
        }
    }

    /// Whether a source gets the list of A-6's check (D-88): Misaki's two dictionaries.
    ///
    /// - Parameter code: The source's code.
    /// - Returns: True for Misaki.
    private static func hasFlapCheck(_ code: String) -> Bool {
        [PipelineConstants.misakiGold, PipelineConstants.misakiSilver]
            .contains(SourceCode(rawValue: code))
    }

    /// Imports one source or reads one name list.
    ///
    /// - Parameter code: The source's code, as the manifest has it.
    /// - Returns: The lines to print: what was read, written, and rejected.
    /// - Throws: `PipelineError` when the source is unknown or has no importer, its file is
    ///   missing or unreadable, or an output cannot be written.
    internal func run(_ code: String) throws(PipelineError) -> [String] {
        let manifest = try Manifest.read(root: root)
        let work = "\(PipelineConstants.workFolder)/\(code)"
        let isList = [PipelineConstants.censusLastNames, PipelineConstants.censusFirstNames]
            .contains(SourceCode(rawValue: code))
        guard isList else {
            let result = try importSource(code, manifest: manifest)
            var lines = [
                "\(code): \(result.rowsRead) rows read, \(result.records.count) records written "
                    + "(\(work).\(PipelineConstants.recordsExtension)), "
                    + "\(result.rejects.count) rows rejected or skipped "
                    + "(\(work)\(PipelineConstants.rejectsSuffix))"
            ]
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
        guard let importer = Self.importer(for: code) else {
            throw .noImporter(code)
        }
        let file = try RawFile.read(code, root: root, manifest: manifest)
        let result = try importer.importRows(from: file.bytes, file: file.path)
        let work = "\(PipelineConstants.workFolder)/\(code)"
        let records = "\(work).\(PipelineConstants.recordsExtension)"
        try SafeFile.write(Data(RecordFile.write(result.records).utf8), to: url(records))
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
