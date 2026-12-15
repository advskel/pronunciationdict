import Foundation
import PronounceKit

/// The importer of CMUdict's `cmudict.dict` (`05` §3).
///
/// Each line is a headword and its ARPAbet (`03` §3.3). `(2)` marks a variant and the text after
/// `#` is a comment, which is ignored. CMUdict is not case-aware, so every record is a `word` in
/// small letters, which the merge decides again (P-SRC, D-101).
internal struct CMUdictImporter: SourceImporter {
    /// Reads the file.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - file: The file's name, for errors.
    /// - Returns: One record for each headword, the rejected lines, and the count of lines.
    /// - Throws: `PipelineError.unreadableFile` when the file is not UTF-8.
    internal func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult {
        guard let text = String(data: data, encoding: .utf8) else {
            throw .unreadableFile(file: file, reason: "not UTF-8")
        }
        var collector = RecordCollector()
        var rejects: [RejectedRow] = []
        var rowsRead = 0
        for (index, line) in text.fileLines
            .enumerated()
        where !line.trimmingSpaces.isEmpty {
            rowsRead += 1
            let row = String(line)
            let location = "line \(index + 1)"
            guard let parsed = ARPAbetLine(row), parsed.suffix == nil || parsed.isVariantNumber
            else {
                rejects.append(RejectedRow(location: location, reason: .malformedRow, text: row))
                continue
            }
            do {
                let ipa = try ARPAbetReader.read(parsed.phonemes)
                // Not case-aware: a word in small letters (D-101).
                collector.add(ipa, spelling: parsed.headword.lowercased(), kind: .word, tags: [])
            } catch {
                rejects.append(RejectedRow(location: location, reason: .notation(error), text: row))
            }
        }
        let made = collector.records()
        let all = rejects + made.rejects
        return ImportResult(
            rowsRead: rowsRead,
            records: made.records,
            rejects: all,
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }
}
