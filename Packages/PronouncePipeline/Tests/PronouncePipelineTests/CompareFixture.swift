import Foundation
import PronounceKit
import PronounceStore

@testable import PronouncePipeline

/// Two small references with made-up symbols, their tables, and dictionaries to compare them with
/// (REQ-EVAL-7).
///
/// The symbols and the shorthand are invented for the tests and are no published dictionary's.
internal enum CompareFixture {
    /// What an entry of a test has besides its spelling, kind, and sounds.
    internal struct Traits {
        /// The sources of each pronunciation.
        internal var sources: [SourceCode] = [PipelineConstants.cmudict]

        /// The context, empty for none.
        internal var context = ""

        /// A word's parts of speech.
        internal var sense: [PronunciationTag] = []
    }

    /// The confidence of every pronunciation, which nothing here reads.
    private static let confidence = 0.9

    /// The first reference's table: `*` is primary stress, `=` separates forms, `~` marks a
    /// partial form, which cannot be completed, and `@` stands before what a headword is about.
    internal static let firstTable =
        [
            "# A comment", "", "file\tfirst.txt", "place\tfirst", "about\t@", "groups\t || ",
            "variants\t=", "partial\t~", "words\tapart", "primary\t*", "secondary\t_",
            "syllabic\tl", "syllabic\tn", "label\tthing\tnoun", "label\tdeed\tverb",
            "label\tman\tperson", "label\tspot\tplace", "label\tbrandish\tother",
            "optional\t<\t>", "symbol\tQ\tu", "symbol\tA\tæ", "symbol\tAA\tɑ", "symbol\tE\tɛ",
            "symbol\tI\tɪ", "symbol\tII\ti", "symbol\tO\toʊ", "symbol\tU\tə", "symbol\tX\tk s",
            "symbol\tSH\tʃ",
        ].joined(separator: "\n") + "\n" + plainConsonants

    /// The second reference's table: `^` is primary stress, `%` either, `.` stands between
    /// syllables, and words mark other countries' forms.
    internal static let secondTable =
        [
            "file\tsecond.txt", "place\tsecond", "groups\t / ", "segments\t;", "variants\t,",
            "partial\t.", "syllables\t.", "ignore\t.", "primary\t^", "secondary\t_", "either\t%",
            "between\talso", "foreign\tabroad", "foreign\tfar away", "skip\tquickly", "reject\t#",
            "cut\t--", "label\tthing\tnoun", "label\tdeed\tverb", "optional\t<\t>",
            "symbol\t1\tæ", "symbol\t2\tɑ", "symbol\t3\tɛ", "symbol\t4\tɪ", "symbol\t5\ti",
            "symbol\t6\toʊ", "symbol\t7\tə", "symbol\t8\tu", "symbol\tzh\tʃ",
        ].joined(separator: "\n") + "\n" + plainConsonants

    /// The consonants both invented notations write as themselves.
    private static let plainConsonants =
        ["b", "d", "f", "h", "k", "l", "m", "n", "p", "s", "t", "v", "w", "z"]
        .map { "symbol\t\($0)\t\($0)\n" }
        .joined() + "symbol\tr\tɹ\n"

    /// Reads rows with one of the tables.
    ///
    /// - Parameters:
    ///   - lines: The reference's lines.
    ///   - table: The table's text.
    /// - Returns: The rows.
    /// - Throws: `PipelineError` when the table is refused.
    internal static func rows(_ lines: [String], table: String) throws -> [ReferenceRow] {
        let read = try ReferenceTable(text: table, path: "test")
        return ReferenceReader(table: read).rows(of: lines.joined(separator: "\n"))
    }

    /// An entry with American pronunciations.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - sounds: The pronunciations, in order.
    ///   - traits: What else it has.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    internal static func entry(
        _ spelling: String,
        _ kind: EntryKind,
        _ sounds: [String],
        _ traits: Traits
    ) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: try sounds.map { ipa in
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: traits.sources,
                    confidence: confidence
                )
            },
            context: traits.context,
            sense: traits.sense
        )
    }

    /// An entry of one source, with no context and no sense.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - sounds: The pronunciations, in order.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    internal static func entry(_ spelling: String, _ kind: EntryKind, _ sounds: [String]) throws
        -> Entry
    {
        try entry(spelling, kind, sounds, Traits())
    }

    /// Writes a dictionary.
    ///
    /// - Parameters:
    ///   - entries: The entries, each with its popularity.
    ///   - url: The file.
    /// - Throws: An error when it cannot be written.
    internal static func write(_ entries: [(entry: Entry, popularity: Int)], to url: URL) throws {
        var rows: [String: SearchKeyRow] = [:]
        var indexed: [IndexedEntry] = []
        for (sort, item) in entries.enumerated() {
            let keys = EntryKey.keys(of: item.entry).map(\.key)
            indexed.append(IndexedEntry(entry: item.entry, sort: sort, keys: keys))
            for key in keys where rows[key] == nil {
                rows[key] = SearchKeyRow(
                    key: key, popularity: item.popularity, display: item.entry.spelling)
            }
        }
        let codes = [PipelineConstants.wiktionary, PipelineConstants.cmudict, .generated]
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try DictionaryWriter.write(
            DictionaryContents(
                dataVersion: "2026-12-22.3",
                sources: codes.enumerated().map { index, code in
                    DictionarySource(
                        code: code,
                        name: code.rawValue,
                        rank: index + 1,
                        license: "l",
                        url: "u",
                        version: "v",
                        credit: "c"
                    )
                },
                entries: indexed,
                searchKeys: rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
            ),
            to: url)
    }
}
