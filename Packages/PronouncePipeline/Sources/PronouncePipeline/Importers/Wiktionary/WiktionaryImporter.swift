import Foundation

/// Imports Wiktionary from kaikki.org's extract (`05` §3, D-139 to D-150).
///
/// It reads the extract twice as a stream, never holding it whole: first the English entries and
/// the names of other languages (D-475), then the entries of the source words that the
/// English ones borrow from. It reads only its own file (REQ-IMP-3) and leaves to the merge
/// whatever needs another source: whether a proper noun is a name (D-144) and whether an original
/// joins an entry (D-150).
internal struct WiktionaryImporter {
    /// The key of a language code in a line.
    private static let languageKey = Array(#""lang_code":"#.utf8)

    /// What a line with a transcription holds.
    internal static let ipaMarker = Array(#""ipa":"#.utf8)

    /// What a line with a borrowing link holds, in any of its templates.
    internal static let borrowingMarker = Array(#"bor"#.utf8)

    /// The key of a word in a line.
    private static let wordKey = Array(#""word":"#.utf8)

    /// What follows an English entry's own word in a line.
    private static let headwordEnd = Array(#"", "lang": "English", "lang_code": "en""#.utf8)

    /// How many bytes before `headwordEnd` hold the word and its key.
    private static let headwordStretch = 600

    /// The space a line may write after a key.
    private static let space = UInt8(ascii: " ")

    /// The quotation mark that ends a word in a line.
    private static let quote = UInt8(ascii: "\"")

    /// The delimiters around a transcription (`03` §3.1, §6).
    private static let delimiters: [Character: Character] = ["/": "/", "[": "]"]

    /// The transcription between a source's delimiters.
    ///
    /// - Parameter ipa: The transcription as Wiktionary writes it.
    /// - Returns: The text inside, or nil when it is not delimited.
    internal static func undelimited(_ ipa: String) -> String? {
        guard ipa.count > 1, let first = ipa.first, let closing = delimiters[first],
            ipa.last == closing
        else {
            return nil
        }
        return String(ipa.dropFirst().dropLast())
    }

    /// The words of a line, read without decoding it: every `"word": "…"` it holds.
    ///
    /// - Parameter line: The line.
    /// - Returns: The words, the entry's own among them.
    internal static func words(in line: Data) -> [String] {
        values(of: wordKey, in: line)
    }

    /// Whether a line holds an English entry, or mentions English inside one, read without
    /// decoding it.
    ///
    /// - Parameter line: The line.
    /// - Returns: True when some `"lang_code"` in it is `"en"`.
    internal static func mentionsEnglish(_ line: Data) -> Bool {
        values(of: languageKey, in: line).contains(WiktionaryTags.english)
    }

    /// The headword of a line's English entry, read without decoding it (REQ-CAT-3).
    ///
    /// The extract writes an entry's own word right before its language, and any other word it
    /// names elsewhere.
    ///
    /// - Parameter line: The line.
    /// - Returns: The headword, or nil when the entry is not English.
    internal static func englishHeadword(in line: Data) -> String? {
        guard let end = line.firstOffset(of: headwordEnd, from: 0) else {
            return nil
        }
        // The word is the last text before the marker, and far shorter than this stretch.
        let start = max(0, end - headwordStretch)
        let base = line.startIndex
        let stretch = Data(line[(base + start)..<(base + end + 1)])
        return words(in: stretch).last
    }

    /// The text values a line gives one key, read without decoding it, with or without a space
    /// after the colon.
    ///
    /// - Parameters:
    ///   - key: The key with its quotation marks and colon.
    ///   - line: The line.
    /// - Returns: The values, in order.
    private static func values(of key: [UInt8], in line: Data) -> [String] {
        var values: [String] = []
        var offset = 0
        let base = line.startIndex
        while let found = line.firstOffset(of: key, from: offset) {
            var start = found + key.count
            while start < line.count, line[base + start] == space {
                start += 1
            }
            guard start < line.count, line[base + start] == quote,
                let end = line.firstOffset(of: [quote], from: start + 1)
            else {
                offset = start
                continue
            }
            if let value = String(bytes: line[(base + start + 1)..<(base + end)], encoding: .utf8) {
                values.append(value)
            }
            offset = end
        }
        return values
    }

    /// Imports the extract.
    ///
    /// - Parameters:
    ///   - url: The extract, already checked against the manifest.
    ///   - file: Its path from the repository's folder, for errors.
    /// - Returns: The records, the rows rejected or skipped, the count of English entries read,
    ///   and the spellings Wiktionary gives as given names or surnames.
    /// - Throws: `PipelineError.unreadableFile` when the extract cannot be read.
    internal func importRows(at url: URL, file: String) throws(PipelineError) -> ImportResult {
        let stream = GzipLineStream(url: url, path: file)
        var english = WiktionaryEnglishPass()
        var names = WiktionaryNamesPass()
        try stream.forEachLine { line in
            english.read(line)
            names.read(line)
        }
        var sources = WiktionarySourcePass(targets: english.targets())
        try stream.forEachLine { line in
            sources.read(line)
        }
        return english.result(sources: sources.found, names: names)
    }
}
