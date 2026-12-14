import Foundation
import PronounceKit

/// The importer of Misaki's `us_gold.json` and `us_silver.json` (`05` §3).
///
/// Each key's value is a Misaki string (`03` §3.2) or an object keyed by tag; a null value is
/// skipped. A tagged value that reads as the same pronunciation as `DEFAULT` adds no tag (D-103).
/// In gold, a key that starts with a capital and has a small letter is a `name` (D-102); silver is
/// not case-aware, so its keys are words in small letters (D-101).
internal struct MisakiImporter: SourceImporter {
    /// The tag of the value used when no other applies; it gives no tag.
    private static let defaultTag = "DEFAULT"

    /// `05` §3: Misaki's tags as P-ENT-3's, in the order they are read; `DEFAULT` comes first.
    private static let tagOrder: [(name: String, tag: PronunciationTag?)] = [
        (defaultTag, nil), ("NOUN", .noun), ("VERB", .verb), ("ADJ", .adjective),
        ("ADV", .adverb), ("VBD", .past), ("VBN", .pastParticiple), ("VBP", .present),
        ("DT", .determiner), ("None", .stressed),
    ]

    /// A-6: Misaki's symbols for the flap (`03` §3.2).
    private static let flapSymbols: Set<Character> = ["ɾ", "T"]

    /// Whether the file is gold, which is case-aware, rather than silver.
    internal let isGold: Bool

    /// Whether a gold key is a name: it starts with a capital and has a small letter (D-102).
    ///
    /// - Parameter key: The key.
    /// - Returns: True for a name.
    internal static func isName(_ key: String) -> Bool {
        guard let first = key.first, first.isUppercase else {
            return false
        }
        return key.contains(where: \.isLowercase)
    }

    /// A key's values in reading order, `DEFAULT` first, with the unknown tags rejected.
    ///
    /// - Parameters:
    ///   - value: The key's value in the file.
    ///   - key: The key.
    ///   - rejects: Where a rejected value goes.
    /// - Returns: Each value's tag name and Misaki text; empty for a null value.
    private static func values(
        of value: Any?, key: String, rejects: inout [RejectedRow]
    ) -> [(name: String, text: String)] {
        switch value {
        case let text as String:
            return [(defaultTag, text)]

        case let tagged as [String: Any]:
            let known = Set(tagOrder.map(\.name))
            for name in tagged.keys.sorted() where !known.contains(name) {
                let location = "\(key) \(name)"
                rejects.append(
                    RejectedRow(location: location, reason: .unknownTag(name), text: key))
            }
            return tagOrder.compactMap { order in
                (tagged[order.name] as? String).map { (order.name, $0) }
            }

        case is NSNull:
            return []

        default:
            rejects.append(RejectedRow(location: key, reason: .malformedRow, text: key))
            return []
        }
    }

    /// Reads the file.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - file: The file's name, for errors.
    /// - Returns: One record for each key, the rejected values, the count of keys, and A-6's list.
    /// - Throws: `PipelineError.unreadableFile` when the file is not a JSON object.
    internal func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult {
        guard let object = try? JSONSerialization.jsonObject(with: data),
            let entries = object as? [String: Any]
        else {
            throw .unreadableFile(file: file, reason: "not a JSON object")
        }
        var collector = RecordCollector()
        var rejects: [RejectedRow] = []
        var flaps: [String] = []
        // A JSON object has no order, so keys are read in a fixed one.
        for key in entries.keys.sorted() {
            let values = Self.values(of: entries[key], key: key, rejects: &rejects)
            let spelling = isGold ? key : key.lowercased()
            let kind: EntryKind = isGold && Self.isName(key) ? .name : .word
            var defaultIPA: String?
            for (name, text) in values {
                if text.contains(where: Self.flapSymbols.contains), !key.lowercased().contains("t")
                {
                    flaps.append("\(key)\t\(name)\t\(text)")
                }
                let ipa: AmericanIPA
                do {
                    ipa = try MisakiReader.read(text)
                } catch {
                    let location = "\(key) \(name)"
                    rejects.append(
                        RejectedRow(location: location, reason: .notation(error), text: text))
                    continue
                }
                if name == Self.defaultTag {
                    defaultIPA = ipa.text
                }
                // D-103: a value that reads as DEFAULT's pronunciation adds no tag.
                let tag = Self.tagOrder.first { $0.name == name }?.tag
                let tags = tag.map { ipa.text == defaultIPA ? [] : [$0] } ?? []
                collector.add(ipa, spelling: spelling, kind: kind, tags: tags)
            }
        }
        let made = collector.records()
        let all = rejects + made.rejects
        return ImportResult(
            rowsRead: entries.count, records: made.records, rejects: all, flapsWithoutT: flaps)
    }
}
