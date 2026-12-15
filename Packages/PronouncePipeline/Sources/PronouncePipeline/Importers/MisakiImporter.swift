import Foundation
import PronounceKit

/// The importer of Misaki's `us_gold.json` and `us_silver.json` (`05` §3).
///
/// Each key's value is a Misaki string (`03` §3.2) or an object keyed by tag; a null value is
/// skipped and counted. A tagged value that reads as the same pronunciation as `DEFAULT`, by
/// REQ-MRG-2's test, adds no tag (D-103). In gold, a key that starts with a capital and has a small
/// letter is a `name`, unless a capital, an apostrophe, and a small letter start it (D-102,
/// D-131); silver is not case-aware, so its keys are words in small letters (D-101).
internal struct MisakiImporter: SourceImporter {
    /// The values of one key in reading order, with what the key's reading counted.
    private struct KeyValues {
        /// Each value's tag name and Misaki text, `DEFAULT` first.
        var values: [(name: String, text: String)] = []

        /// How many of the key's values were null.
        var nulls = 0
    }

    /// The tag of the value used when no other applies; it gives no tag.
    private static let defaultTag = "DEFAULT"

    /// `05` §3: Misaki's tags as P-ENT-3's, in the order they are read; `DEFAULT` comes first.
    private static let tagOrder: [(name: String, tag: PronunciationTag?)] = [
        (defaultTag, nil), ("NOUN", .noun), ("VERB", .verb), ("ADJ", .adjective),
        ("ADV", .adverb), ("VBD", .past), ("VBN", .pastParticiple), ("VBP", .present),
        ("DT", .determiner), ("None", .stressed),
    ]

    /// The apostrophe as the merge key writes every one of P-KEY-2's (REQ-KEY-4).
    private static let writtenApostrophe = "'"

    /// D-131: where a capital, an apostrophe, and a small letter make a key's start a word.
    private static let wordStart = (apostrophe: 1, small: 2, length: 3)

    /// Whether the file is gold, which is case-aware, rather than silver.
    internal let isGold: Bool

    /// Whether a gold key is a name: it starts with a capital and has a small letter (D-102),
    /// and is not a capital, an apostrophe, and a small letter at its start, as *I'm*, *I'll*, and
    /// *A's* are (D-131).
    ///
    /// - Parameter key: The key.
    /// - Returns: True for a name.
    internal static func isName(_ key: String) -> Bool {
        let start = Array(key.prefix(wordStart.length))
        guard let first = start.first, first.isUppercase else {
            return false
        }
        // D-131: an apostrophe is any of P-KEY-2's, as PronounceKit's merge key reads them.
        if start.count == wordStart.length, start[wordStart.small].isLowercase,
            SpellingKeys.mergeKey(String(start[wordStart.apostrophe])) == writtenApostrophe
        {
            return false
        }
        return key.contains(where: \.isLowercase)
    }

    /// A key's values in reading order, `DEFAULT` first, with the unknown tags and the values of
    /// the wrong type rejected.
    ///
    /// - Parameters:
    ///   - value: The key's value in the file.
    ///   - key: The key.
    ///   - rejects: Where a rejected value goes.
    /// - Returns: Each value's tag name and Misaki text, and how many values were null.
    private static func values(
        of value: Any?, key: String, rejects: inout [RejectedRow]
    ) -> KeyValues {
        var read = KeyValues()
        switch value {
        case let text as String:
            read.values = [(defaultTag, text)]

        case let tagged as [String: Any]:
            let known = Set(tagOrder.map(\.name))
            for name in tagged.keys.sorted() where !known.contains(name) {
                let location = "\(key) \(name)"
                rejects.append(
                    RejectedRow(location: location, reason: .unknownTag(name), text: key))
            }
            for order in tagOrder {
                switch tagged[order.name] {
                case nil:
                    continue

                case let text as String:
                    read.values.append((order.name, text))

                case is NSNull:
                    read.nulls += 1

                default:
                    // REQ-IMP-2, R1-37: a value that is neither text nor null is rejected.
                    let location = "\(key) \(order.name)"
                    rejects.append(
                        RejectedRow(location: location, reason: .malformedRow, text: key))
                }
            }

        case is NSNull:
            read.nulls = 1

        default:
            rejects.append(RejectedRow(location: key, reason: .malformedRow, text: key))
        }
        return read
    }

    /// Reads the file.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - file: The file's name, for errors.
    /// - Returns: One record for each key, the rejected values, the count of keys and of null
    ///   values, and A-6's list.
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
        var nulls = 0
        // A JSON object has no order, so keys are read in a fixed one.
        for key in entries.keys.sorted() {
            let read = Self.values(of: entries[key], key: key, rejects: &rejects)
            nulls += read.nulls
            let spelling = isGold ? key : key.lowercased()
            let kind: EntryKind = isGold && Self.isName(key) ? .name : .word
            var defaultIPA: AmericanIPA?
            for (name, text) in read.values {
                // A-6: the flap symbols are PronounceKit's (R1-3).
                if text.contains(where: MisakiReader.flapSymbols.contains),
                    !key.lowercased().contains("t")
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
                    defaultIPA = ipa
                }
                // D-103: a tagged value that is the same sound as DEFAULT's, by REQ-MRG-2's test,
                // adds no tag and no pronunciation: DEFAULT's already covers it (R1-33).
                if name != Self.defaultTag, let defaultIPA, ipa.isSameSound(as: defaultIPA) {
                    continue
                }
                let tag = Self.tagOrder.first { $0.name == name }?.tag
                collector.add(ipa, spelling: spelling, kind: kind, tags: tag.map { [$0] } ?? [])
            }
        }
        let made = collector.records()
        let all = rejects + made.rejects
        return ImportResult(
            rowsRead: entries.count,
            records: made.records,
            rejects: all,
            nullsSkipped: nulls,
            flapsWithoutT: flaps
        )
    }
}
