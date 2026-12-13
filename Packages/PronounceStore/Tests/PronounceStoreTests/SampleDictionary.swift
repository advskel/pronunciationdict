import Foundation
import PronounceKit

@testable import PronounceStore

/// A small dictionary for the tests, and temporary files to write it to.
internal enum SampleDictionary {
    /// The Wikipedia source.
    internal static let wikipedia = SourceCode(rawValue: "wikipedia")

    /// The CMUdict source.
    internal static let cmudict = SourceCode(rawValue: "cmudict")

    /// The popularity every sample key gets.
    internal static let popularity = 100

    /// The data version of the sample.
    internal static let dataVersion = "2026-12-13"

    /// Wikipedia's confidence alone (P-CONF-3).
    private static let wikipediaConfidence = 0.85

    /// CMUdict's confidence alone (P-CONF-3).
    private static let cmudictConfidence = 0.75

    /// CMUdict's rank (P-SRC).
    private static let cmudictRank = 9

    /// Wikipedia's rank (P-SRC).
    private static let wikipediaRank = 2

    /// The sources, out of rank order on purpose.
    internal static let sources = [
        DictionarySource(
            code: cmudict,
            name: "CMUdict",
            rank: cmudictRank,
            license: "BSD-2-Clause",
            url: "https://github.com/cmusphinx/cmudict",
            version: "7479086",
            credit: "CMUdict"
        ),
        DictionarySource(
            code: wikipedia,
            name: "Wikipedia",
            rank: wikipediaRank,
            license: "CC-BY-SA-4.0",
            url: "https://en.wikipedia.org",
            version: "2026-12-01",
            credit: "Wikipedia contributors"
        ),
    ]

    /// A pronunciation from CMUdict.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - label: Its label.
    ///   - note: Its note, if any.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it is invalid.
    internal static func cmudictPron(
        _ ipa: String,
        label: PronunciationLabel,
        note: String?
    ) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: label,
            sources: [cmudict],
            confidence: cmudictConfidence,
            note: note
        )
    }

    /// A pronunciation from Wikipedia, with the articles that give it.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - label: Its label.
    ///   - articles: The articles' titles.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it is invalid.
    internal static func wikipediaPron(
        _ ipa: String,
        label: PronunciationLabel,
        articles: [String]
    ) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: label,
            sources: [wikipedia],
            confidence: wikipediaConfidence,
            references: articles.map { SourceReference(source: wikipedia, text: $0) }
        )
    }

    /// One entry's makings with a plain CMUdict pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - keys: The keys.
    ///   - ipa: The one pronunciation.
    /// - Returns: The makings, with no place in `sort` order yet.
    /// - Throws: `EntryError` if the pronunciation is invalid.
    private static func plain(
        _ spelling: String,
        kind: EntryKind,
        context: String,
        keys: [String],
        ipa: String
    ) throws -> EntrySpec {
        EntrySpec(
            spelling: spelling,
            kind: kind,
            context: context,
            keys: keys,
            prons: [try cmudictPron(ipa, label: .common, note: nil)]
        )
    }

    /// The sample's words and names, in `sort` order.
    ///
    /// - Returns: The makings, with no place in `sort` order yet.
    /// - Throws: `EntryError` if one is invalid.
    private static func wordsAndNames() throws -> [EntrySpec] {
        let lead = EntrySpec(
            spelling: "lead",
            kind: .word,
            context: "",
            keys: ["lead"],
            prons: [
                try cmudictPron("lid", label: .common, note: "verb"),
                try cmudictPron("lɛd", label: .also, note: "noun: metal"),
            ]
        )
        let jordan = EntrySpec(
            spelling: "Jordan",
            kind: .name,
            context: "",
            keys: ["jordan"],
            prons: [
                try wikipediaPron(
                    "ˈdʒɔɹdən",
                    label: .common,
                    articles: ["Jordan (surname)", "Jordan (given name)"]
                )
            ]
        )
        return [
            lead,
            try plain("ice cream", kind: .word, context: "", keys: ["icecream"], ipa: "ˈaɪs ˌkɹim"),
            try plain("Peabody", kind: .name, context: "", keys: ["peabody"], ipa: "ˈpibɑdi"),
            jordan,
        ]
    }

    /// The sample's places and people, in `sort` order.
    ///
    /// - Returns: The makings, with no place in `sort` order yet.
    /// - Throws: `EntryError` if one is invalid.
    private static func specificEntries() throws -> [EntrySpec] {
        let peabody = EntrySpec(
            spelling: "Peabody",
            kind: .place,
            context: "Peabody, Massachusetts",
            keys: ["peabody", "peabodymassachusetts", "peabodyma"],
            prons: [
                try wikipediaPron(
                    "ˈpibədi",
                    label: .local,
                    articles: ["Peabody, Massachusetts"]
                )
            ]
        )
        return [
            peabody,
            try plain(
                "Łódź",
                kind: .place,
                context: "Łódź, Poland",
                keys: ["lodz", "lodzpoland"],
                ipa: "wutʃ"
            ),
            try plain(
                "Martha's Vineyard",
                kind: .place,
                context: "Martha's Vineyard, Massachusetts",
                keys: ["marthasvineyard", "marthasvineyardmassachusetts"],
                ipa: "ˈmɑɹθəz ˈvɪnjɚd"
            ),
            try plain(
                "Düsseldorf",
                kind: .place,
                context: "Düsseldorf, Germany",
                keys: ["dusseldorf", "duesseldorf", "dusseldorfgermany"],
                ipa: "ˈdusəlˌdɔɹf"
            ),
            try conan(),
        ]
    }

    /// The sample's person, whose name has an apostrophe.
    ///
    /// - Returns: The makings, with no place in `sort` order yet.
    /// - Throws: `EntryError` if it is invalid.
    private static func conan() throws -> EntrySpec {
        EntrySpec(
            spelling: "Conan O'Brien",
            kind: .person,
            context: "Conan O'Brien",
            keys: ["conanobrien"],
            prons: [
                try wikipediaPron(
                    "ˈkoʊnən oʊˈbɹaɪən",
                    label: .common,
                    articles: ["Conan O'Brien"]
                )
            ]
        )
    }

    /// The sample entries' makings, out of `sort` order on purpose.
    ///
    /// - Returns: The makings.
    /// - Throws: `EntryError` if one is invalid.
    internal static func specs() throws -> [EntrySpec] {
        let ordered = try wordsAndNames() + specificEntries()
        return ordered.enumerated().map { index, spec in spec.placed(at: index + 1) }.reversed()
    }

    /// The contents of a dictionary of some entries.
    ///
    /// - Parameter specs: The entries' makings.
    /// - Returns: The contents, with a `search_key` row for each key.
    /// - Throws: `EntryError` if an entry is invalid.
    internal static func contents(of specs: [EntrySpec]) throws -> DictionaryContents {
        let entries = try specs.map { spec in
            IndexedEntry(
                entry: try Entry(
                    spelling: spec.spelling,
                    kind: spec.kind,
                    pronunciations: spec.prons,
                    context: spec.context
                ),
                sort: spec.sort,
                keys: spec.keys
            )
        }
        var rows: [String: SearchKeyRow] = [:]
        for item in entries {
            for key in item.keys where rows[key] == nil {
                rows[key] = SearchKeyRow(
                    key: key, popularity: popularity, display: item.entry.spelling)
            }
        }
        return DictionaryContents(
            dataVersion: dataVersion,
            sources: sources,
            entries: entries,
            searchKeys: Array(rows.values)
        )
    }

    /// The sample's contents.
    ///
    /// - Returns: The contents.
    /// - Throws: `EntryError` if an entry is invalid.
    internal static func contents() throws -> DictionaryContents {
        try contents(of: specs())
    }

    /// A path for a new file in a new temporary folder.
    ///
    /// - Returns: The path; nothing is there yet.
    /// - Throws: An error if the folder cannot be made.
    internal static func newURL() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("PronounceStoreTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("dictionary.sqlite")
    }

    /// Writes contents to a new temporary file.
    ///
    /// - Parameter contents: The contents.
    /// - Returns: The file.
    /// - Throws: An error if writing fails.
    internal static func written(_ contents: DictionaryContents) throws -> URL {
        let url = try newURL()
        try DictionaryWriter.write(contents, to: url)
        return url
    }

    /// Writes the sample to a new temporary file.
    ///
    /// - Returns: The file.
    /// - Throws: An error if writing fails.
    internal static func written() throws -> URL {
        try written(contents())
    }
}
