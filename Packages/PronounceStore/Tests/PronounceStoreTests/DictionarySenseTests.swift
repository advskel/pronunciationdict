import Foundation
import GRDB
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of `entry.sense`, which schema version 3 added (REQ-DB-1, REQ-DB-2, D-430).
@Suite(.temporaryFolder)
internal struct DictionarySenseTests {
    /// A file with the word *affect* as a verb, then as a noun.
    ///
    /// - Returns: The file.
    /// - Throws: An error if it cannot be written.
    private static func affect() throws -> URL {
        let entry = { (sense: PronunciationTag, ipa: String) throws in
            try Entry(
                spelling: "affect",
                kind: .word,
                pronunciations: [
                    Pronunciation(
                        ipa: ipa,
                        language: .americanEnglish,
                        label: .common,
                        sources: [SampleDictionary.wikipedia],
                        confidence: 0.85
                    )
                ],
                sense: [sense]
            )
        }
        let contents = DictionaryContents(
            dataVersion: SampleDictionary.dataVersion,
            sources: SampleDictionary.sources,
            entries: [
                IndexedEntry(entry: try entry(.verb, "əˈfɛkt"), sort: 1, keys: ["affect"]),
                IndexedEntry(entry: try entry(.noun, "ˈæfɛkt"), sort: 2, keys: ["affect"]),
            ],
            searchKeys: [SearchKeyRow(key: "affect", popularity: 1, display: "affect")]
        )
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(contents, to: url)
        return url
    }

    @Test
    internal func `REQ-DB-1 a word's senses are written and read back, in order`() async throws {
        let read = try await DictionaryReader(url: Self.affect()).entries(forKey: "affect")
        #expect(read.map(\.sense) == [[.verb], [.noun]])
    }

    @Test
    internal func `REQ-REV-8 entries with a detail or a sense are read, but no sourced name`()
        async throws
    {
        let words = try await DictionaryReader(url: Self.affect()).describedEntries()
        #expect(words.map(\.sense) == [[.verb], [.noun]])
        let described = { (kind: EntryKind, detail: String?) throws in
            try Entry(
                spelling: detail == "given name" ? "Peabo" : "Peabody",
                kind: kind,
                pronunciations: [
                    Pronunciation(
                        ipa: "ˈpibədi",
                        language: .americanEnglish,
                        label: .common,
                        sources: [SampleDictionary.wikipedia],
                        confidence: 0.85
                    )
                ],
                detail: detail,
                isDetailFromAI: kind == .place || detail == "given name"
            )
        }
        let entries = try [
            described(.place, "City in Massachusetts"), described(.name, "surname"),
            described(.brand, nil), described(.name, "given name"),
        ]
        let contents = DictionaryContents(
            dataVersion: SampleDictionary.dataVersion,
            sources: SampleDictionary.sources,
            entries: entries.enumerated().map { place, entry in
                IndexedEntry(entry: entry, sort: place + 1, keys: ["peabody"])
            },
            searchKeys: [SearchKeyRow(key: "peabody", popularity: 1, display: "Peabody")]
        )
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(contents, to: url)
        // What the review wrote of a name is checked (REQ-REV-12).
        #expect(
            try await DictionaryReader(url: url).describedEntries() == [entries[0], entries[3]])
    }

    @Test
    internal func `REQ-DB-1 a sense that names no part of speech is damage`() throws {
        let url = try Self.affect()
        try DatabaseQueue(path: url.path).write { database in
            try database.execute(sql: "UPDATE entry SET sense = 'metal' WHERE id = 2")
        }
        #expect(try DictionaryCheck.problems(in: url).count == 1)
    }
}
