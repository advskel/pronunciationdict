import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the order in which `DictionaryReader` reads rare names (REQ-READ-6, R8-24).
@Suite(.temporaryFolder)
internal struct DictionaryReaderEdgeTests {
    /// A name that only the AI gives, with one American pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - ipa: Its sound.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func name(_ spelling: String, _ ipa: String) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: .name,
            pronunciations: [
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .aiAnswer,
                    sources: [.generated],
                    confidence: 0.9,
                    reviewed: false)
            ])
    }

    @Test
    internal func `REQ-READ-6 rare names come most popular first, not least`() async throws {
        let sources =
            SampleDictionary.sources + [
                DictionarySource(
                    code: .generated,
                    name: "generated",
                    rank: 20,
                    license: "CC-BY-SA-4.0",
                    url: "https://example.org",
                    version: "1",
                    credit: "generated")
            ]
        let popularity = ["Karinx": 5, "Karimz": 50, "Karilq": 20]
        let entries = try popularity.keys.sorted().map { try Self.name($0, "kəˈɹin") }
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(
            DictionaryContents(
                dataVersion: SampleDictionary.dataVersion,
                sources: sources,
                entries: entries.enumerated().map { place, entry in
                    IndexedEntry(
                        entry: entry, sort: place, keys: [SpellingKeys.searchKey(entry.spelling)])
                },
                searchKeys: entries.map { entry in
                    SearchKeyRow(
                        key: SpellingKeys.searchKey(entry.spelling),
                        popularity: popularity[entry.spelling] ?? 1,
                        display: entry.spelling,
                        isListed: false)
                }
            ),
            to: url)
        let reader = try DictionaryReader(url: url)
        #expect(
            try await reader.rareKeys(startingWith: "kar", limit: 3).map(\.display) == [
                "Karimz", "Karilq", "Karinx",
            ])
        #expect(
            try await reader.rareKeys(startingWith: "kar", limit: 1).map(\.display) == ["Karimz"])
    }
}
