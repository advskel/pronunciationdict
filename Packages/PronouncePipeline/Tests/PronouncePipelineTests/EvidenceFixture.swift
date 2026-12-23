import Foundation
import PronounceKit
import PronounceStore

@testable import PronouncePipeline

/// Hand-written answers of Wikipedia's API, entries of Wiktionary, and described entries, for the
/// tests of the check of the AI's descriptions (REQ-REV-8 to -12).
internal enum EvidenceFixture {
    /// The pronunciation of every entry, which no test looks at.
    private static let ipa = "ˈɑɹlbɚɡ"

    /// Its confidence.
    private static let confidence = 0.85

    /// The popularity of the first entry of a dictionary; each after it has one less.
    private static let firstPopularity = 90

    /// A page that does not exist.
    ///
    /// - Parameter title: The title.
    /// - Returns: The page, as JSON.
    internal static func missing(_ title: String) -> [String: Any] {
        ["title": title, "missing": true]
    }

    /// An article, or a page of several meanings.
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - text: The wikitext.
    ///   - properties: Its page properties.
    /// - Returns: The page, as JSON.
    private static func page(_ title: String, _ text: String, properties: [String: String])
        -> [String: Any]
    {
        [
            "title": title, "pageprops": properties,
            "revisions": [["revid": 1, "slots": ["main": ["content": text]]]],
        ]
    }

    /// An article without a short description.
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - text: The wikitext.
    /// - Returns: The page, as JSON.
    internal static func page(_ title: String, _ text: String) -> [String: Any] {
        page(title, text, properties: [:])
    }

    /// An article with a short description.
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - text: The wikitext.
    ///   - short: The short description.
    /// - Returns: The page, as JSON.
    internal static func page(_ title: String, _ text: String, short: String) -> [String: Any] {
        page(title, text, properties: ["wikibase-shortdesc": short])
    }

    /// A page of several meanings.
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - text: The wikitext.
    /// - Returns: The page, as JSON.
    internal static func meanings(_ title: String, _ text: String) -> [String: Any] {
        page(title, text, properties: ["disambiguation": ""])
    }

    /// An answer of the API that followed no redirect.
    ///
    /// - Parameter pages: The pages.
    /// - Returns: The answer, on one line.
    internal static func answer(_ pages: [[String: Any]]) -> String {
        answer(pages, redirects: [:])
    }

    /// An answer of the API.
    ///
    /// - Parameters:
    ///   - pages: The pages.
    ///   - redirects: Where each title leads that is no page's own.
    /// - Returns: The answer, on one line.
    internal static func answer(_ pages: [[String: Any]], redirects: [String: String]) -> String {
        let moves = redirects.map { ["from": $0.key, "to": $0.value] }
        let body: [String: Any] = ["query": ["pages": pages, "redirects": moves]]
        let data = try? JSONSerialization.data(withJSONObject: body, options: .sortedKeys)
        return String(bytes: data ?? Data(), encoding: .utf8) ?? ""
    }

    /// A line of the Wiktionary extract.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - part: The part of speech.
    ///   - senses: The senses, each as JSON.
    /// - Returns: The line.
    internal static func defined(_ word: String, _ part: String, _ senses: [String]) -> Data {
        Data(
            (#"{"pos": "\#(part)", "word": "\#(word)", "lang": "English", "lang_code": "en", "#
                + #""senses": [\#(senses.joined(separator: ", "))]}"#).utf8)
    }

    /// An entry the AI described, with an AI answer's pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - detail: The description.
    ///   - context: The context.
    /// - Returns: The entry.
    /// - Throws: An error if it breaks a rule.
    internal static func entry(
        _ spelling: String, _ kind: EntryKind, _ detail: String, context: String
    ) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: [
                Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .aiAnswer,
                    sources: [.generated],
                    confidence: confidence
                )
            ],
            context: context,
            detail: detail,
            isDetailFromAI: true
        )
    }

    /// An entry the AI described, without a context.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - detail: The description.
    /// - Returns: The entry.
    /// - Throws: An error if it breaks a rule.
    internal static func entry(_ spelling: String, _ kind: EntryKind, _ detail: String) throws
        -> Entry
    {
        try entry(spelling, kind, detail, context: "")
    }

    /// An entry of the article of Wikipedia titled with its spelling, which describes it.
    ///
    /// - Parameters:
    ///   - title: The spelling and the title.
    ///   - kind: The kind.
    ///   - detail: The description.
    /// - Returns: The entry.
    /// - Throws: An error if it breaks a rule.
    internal static func article(_ title: String, _ kind: EntryKind, _ detail: String) throws
        -> Entry
    {
        try Entry(
            spelling: title,
            kind: kind,
            pronunciations: [
                Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: [.wikipedia],
                    confidence: confidence,
                    references: [SourceReference(source: .wikipedia, text: title)]
                )
            ],
            context: title,
            detail: detail
        )
    }

    /// Writes a repository's dictionary with some entries, the first the most popular.
    ///
    /// - Parameters:
    ///   - entries: The entries.
    ///   - root: The repository.
    /// - Throws: An error if it cannot be written.
    internal static func write(_ entries: [Entry], to root: TemporaryRoot) throws {
        let keys = entries.map { SpellingKeys.searchKey($0.spelling) }
        let ranked = Dictionary(uniqueKeysWithValues: zip(keys, keys.indices))
        let rows = ranked.keys.sorted().map { key in
            SearchKeyRow(key: key, popularity: firstPopularity - (ranked[key] ?? 0), display: key)
        }
        let sources = [SourceCode.wikipedia, .generated].enumerated().map { place, code in
            DictionarySource(
                code: code,
                name: code.rawValue,
                rank: place + 1,
                license: "l",
                url: "https://example.org",
                version: "v",
                credit: "c"
            )
        }
        let contents = DictionaryContents(
            dataVersion: "2026-12-23",
            sources: sources,
            entries: entries.enumerated().map { place, entry in
                IndexedEntry(entry: entry, sort: place + 1, keys: [keys[place]])
            },
            searchKeys: rows
        )
        _ = try DictionaryBuilder(sizeLimit: PipelineConstants.largestDictionary)
            .build(contents, to: root.url.appendingPathComponent(PipelineConstants.dictionaryPath))
    }
}
