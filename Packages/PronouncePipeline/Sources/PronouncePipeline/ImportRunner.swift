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

    /// Imports one source or reads one name list.
    ///
    /// - Parameter code: The source's code, as the manifest has it.
    /// - Returns: The lines to print: what was read, written, and rejected.
    /// - Throws: `PipelineError` when the source is unknown or has no importer, its file is
    ///   missing or unreadable, or an output cannot be written.
    internal func run(_ code: String) throws(PipelineError) -> [String] {
        let source = try Manifest.read(root: root).source(code)
        let file = source.files[0].name
        let path = "\(PipelineConstants.rawFolder)/\(code)/\(file)"
        let isList = [PipelineConstants.censusLastNames, PipelineConstants.censusFirstNames]
            .contains(SourceCode(rawValue: code))
        let importer = Self.importer(for: code)
        guard isList || importer != nil else {
            throw .noImporter(code)
        }
        guard let data = FileManager.default.contents(atPath: url(path).path) else {
            throw .missingInput(path)
        }
        let work = "\(PipelineConstants.workFolder)/\(code)"
        guard let importer else {
            let list = try NameList(rows: Workbook.rows(of: data, file: path), file: path)
            try writeLog(list.rejects, to: work + PipelineConstants.rejectsSuffix)
            return [
                "\(code): \(list.names.count) names read, \(list.rejects.count) rows rejected "
                    + "(\(work)\(PipelineConstants.rejectsSuffix))"
            ]
        }
        let result = try importer.importRows(from: data, file: path)
        let records = "\(work).\(PipelineConstants.recordsExtension)"
        try SafeFile.write(Data(RecordFile.write(result.records).utf8), to: url(records))
        try writeLog(result.rejects, to: work + PipelineConstants.rejectsSuffix)
        var lines = [
            "\(code): \(result.rowsRead) rows read, \(result.records.count) records written "
                + "(\(records)), \(result.rejects.count) rows rejected or skipped "
                + "(\(work)\(PipelineConstants.rejectsSuffix))"
        ]
        if code == PipelineConstants.misakiGold.rawValue
            || code == PipelineConstants.misakiSilver.rawValue
        {
            let flaps = work + PipelineConstants.flapCheckSuffix
            let text = result.flapsWithoutT.map { $0 + "\n" }.joined()
            try SafeFile.write(Data(text.utf8), to: url(flaps))
            lines.append(
                "A-6: \(result.flapsWithoutT.count) values have a flap and no t in the spelling "
                    + "(\(flaps))")
        }
        return lines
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
