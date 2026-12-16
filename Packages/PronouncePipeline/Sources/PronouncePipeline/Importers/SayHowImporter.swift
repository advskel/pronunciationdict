import Foundation
import PronounceKit
import SwiftSoup

/// The importer of Say How?, from M1's snapshot of its page (`05` §3, D-170).
///
/// The page lists each public figure as one plain item, "Last, First (respelling)". Each becomes
/// a `person` whose context is "First Last" and whose spelling is the part of the name the
/// respelling pronounces (REQ-IMP-4, D-176), read with Say How?'s key (`03` §3.6).
internal struct SayHowImporter: SourceImporter {
    /// The page's file name inside the archive.
    private static let pageName = "say-how.html"

    /// The lists of names on the page: its plain items, one for each figure.
    private static let itemSelector = "ul.is-style-nobullet > li"

    /// The parenthesis that opens a respelling.
    private static let open: Character = "("

    /// The parenthesis that closes a respelling.
    private static let close: Character = ")"

    /// The stray characters some items have after the closing parenthesis: a private-use space
    /// (U+F020) and an underscore (D-197).
    private static let strayEndings: Set<Character> = ["\u{F020}", "_"]

    /// Reads one item.
    ///
    /// - Parameter written: The item's text, such as `Picoult, Jodi (PĒ-kō)`.
    /// - Returns: Its record.
    /// - Throws: `RejectReason` when its shape, name, or respelling cannot be read, no part of
    ///   the name fits, or the record breaks a rule.
    internal static func record(from written: String) throws(RejectReason) -> Record {
        // D-197: a stray character after the closing parenthesis is trimmed.
        var item = Substring(written)
        while let last = item.last, strayEndings.contains(last) || last.isWhitespace {
            item.removeLast()
        }
        guard item.last == close, let start = item.lastIndex(of: open) else {
            throw .malformedRow
        }
        let respelling = String(item[item.index(after: start)..<item.index(before: item.endIndex)])
            .trimmingCharacters(in: .whitespaces)
        guard !respelling.isEmpty else {
            throw .noRespelling
        }
        guard let name = RespelledName(String(item[..<start])) else {
            throw .unreadableName
        }
        // D-196: a respelling with more pieces than the name has words.
        guard let lined = name.lined(respelling) else {
            throw .nothingFits
        }
        let ipa: AmericanIPA
        do {
            ipa = try SayHowReader.read(lined)
        } catch {
            throw .notation(error)
        }
        guard
            let spelling = PronouncedPart.part(
                of: name.context,
                surname: name.surname,
                readings: [ipa],
                kind: .person
            )
        else {
            throw .nothingFits
        }
        do {
            return try Record(
                spelling: spelling,
                kind: .person,
                pronunciations: [RecordPronunciation(ipa: ipa.text)],
                context: name.context
            )
        } catch {
            throw .record(error)
        }
    }

    /// Reads the snapshot.
    ///
    /// - Parameters:
    ///   - data: The snapshot archive's bytes.
    ///   - file: The archive's path, for errors.
    /// - Returns: One record for each item that reads, the rejected items, and the count.
    /// - Throws: `PipelineError.unreadableFile` when the archive or its page cannot be read.
    internal func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult {
        let files = try TarArchive.files(in: data, file: file)
        guard let page = files.first(where: { $0.key.hasSuffix("/" + Self.pageName) })?.value,
            let html = String(data: page, encoding: .utf8)
        else {
            throw .unreadableFile(file: file, reason: "no UTF-8 \(Self.pageName) in the archive")
        }
        let items: [String]
        do {
            items = try SwiftSoup.parse(html).select(Self.itemSelector).array().map { item in
                try SnapshotText.plain(item.text())
            }
        } catch {
            throw .unreadableFile(file: file, reason: "its page cannot be read as HTML")
        }
        var records: [Record] = []
        var rejects: [RejectedRow] = []
        for (index, item) in items.enumerated() {
            let location = "item \(index + 1)"
            do throws(RejectReason) {
                records.append(try Self.record(from: item))
            } catch {
                rejects.append(RejectedRow(location: location, reason: error, text: item))
            }
        }
        return ImportResult(
            rowsRead: items.count,
            records: records,
            rejects: rejects,
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }
}
