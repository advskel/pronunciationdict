import Foundation
import PronounceKit

/// JMnedict's names of people, with their characters (D-496).
///
/// Names in katakana alone are foreign, and those of no known kind are mostly places, so both are
/// left out.
internal struct JapaneseNames: Sendable {
    /// The kinds of a person's name in the file.
    private static let kinds: Set<String> = ["surname", "fem", "masc", "given"]

    /// The names in characters, the first in the file first, by the name in small Latin letters.
    internal private(set) var characters: [String: [String]] = [:]

    /// Reads the file.
    ///
    /// - Parameters:
    ///   - url: The packed XML file.
    ///   - path: Its path, for the error.
    /// - Throws: `PipelineError.unreadableFile` for a broken file or one without a name.
    internal init(url: URL, path: String) throws(PipelineError) {
        var written: [String] = []
        var readings: [String] = []
        var isPerson = false
        var found: [String: [String]] = [:]
        try GzipLineStream(url: url, path: path).forEachLine { line in
            let text = String(bytes: line, encoding: .utf8) ?? ""
            if let name = Self.content(of: "keb", in: text) {
                written.append(name)
            } else if let reading = Self.content(of: "reb", in: text) {
                readings.append(reading)
            } else if let kind = Self.content(of: "name_type", in: text) {
                isPerson = isPerson || Self.kinds.contains(String(kind.dropFirst().dropLast()))
            } else if text == "</entry>" {
                for reading in readings where isPerson {
                    for name in written {
                        if let letters = KanaReading.letters(of: reading, written: name),
                            !letters.isEmpty, found[letters]?.contains(name) != true
                        {
                            found[letters, default: []].append(name)
                        }
                    }
                }
                (written, readings, isPerson) = ([], [], false)
            }
        }
        guard !found.isEmpty else {
            throw .unreadableFile(file: path, reason: "it has no name")
        }
        characters = found
    }

    /// Whether a record says how a name is written in Japanese.
    ///
    /// - Parameter record: The record.
    /// - Returns: True when it has a Japanese spelling.
    internal static func isWritten(_ record: Record) -> Bool {
        record.pronunciations.contains(where: isJapanese)
    }

    /// Whether a pronunciation says how a name is written in Japanese.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: True when it has a Japanese spelling.
    private static func isJapanese(_ pronunciation: RecordPronunciation) -> Bool {
        pronunciation.language.languageSubtag == "ja" && pronunciation.written != nil
    }

    /// What an element that fills a line holds.
    ///
    /// - Parameters:
    ///   - element: The element.
    ///   - line: The line.
    /// - Returns: Its text, or nil for another line.
    private static func content(of element: String, in line: String) -> String? {
        let (start, end) = ("<\(element)>", "</\(element)>")
        guard line.hasPrefix(start), line.hasSuffix(end) else {
            return nil
        }
        return String(line.dropFirst(start.count).dropLast(end.count))
    }

    /// A record with characters that JMnedict has for the name.
    ///
    /// The AI's characters stay when JMnedict has them for the name, or has none; otherwise
    /// JMnedict's first take their place, since the AI may have made its own up.
    ///
    /// - Parameter record: The record.
    /// - Returns: The record, changed or not.
    internal func corrected(_ record: Record) -> Record {
        guard let known = characters[SpellingKeys.searchKey(record.spelling)],
            let first = known.first
        else {
            return record
        }
        let pronunciations = record.pronunciations.map { one in
            guard Self.isJapanese(one), let written = one.written, !known.contains(written.text)
            else {
                return one
            }
            return RecordPronunciation(
                ipa: one.ipa,
                language: one.language,
                label: one.label,
                tags: one.tags,
                reviewed: one.reviewed,
                written: NativeSpelling(first)
            )
        }
        let corrected = try? Record(
            spelling: record.spelling,
            kind: record.kind,
            pronunciations: pronunciations,
            context: record.context,
            detail: record.detail,
            reference: record.reference
        )
        return corrected ?? record
    }
}
