import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of `pron.written` and `pron.traditional`, which schema version 4 added (REQ-DB-1,
/// REQ-ENT-10, D-472).
@Suite(.temporaryFolder)
internal struct DictionaryNativeTests {
    @Test
    internal func `REQ-DB-1 native forms are written and read back with the parts they have`()
        async throws
    {
        let make = { (ipa: String, code: String, written: NativeSpelling?) throws in
            try Pronunciation(
                ipa: ipa,
                language: try #require(LanguageTag(code)),
                label: code == "en-US" ? .common : .original,
                sources: [SampleDictionary.wikipedia],
                confidence: 0.85,
                written: written
            )
        }
        let entry = try Entry(
            spelling: "Wei",
            kind: .name,
            pronunciations: [
                make("weɪ", "en-US", nil),
                make("weɪ̯˧˥", "zh", NativeSpelling("韦", traditional: "韋")),
                make("", "zh", NativeSpelling("魏")),
                make("we", "ko", nil),
                make("", "vi", nil),
            ]
        )
        let contents = DictionaryContents(
            dataVersion: SampleDictionary.dataVersion,
            sources: SampleDictionary.sources,
            entries: [IndexedEntry(entry: entry, sort: 1, keys: ["wei"])],
            searchKeys: [SearchKeyRow(key: "wei", popularity: 1, display: "Wei")]
        )
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(contents, to: url)
        #expect(try DictionaryCheck.problems(in: url).isEmpty)
        #expect(try await DictionaryReader(url: url).entries(forKey: "wei") == [entry])
    }

    @Test
    internal func `REQ-GEN-1 the search keys of a kind are those of its entries only`()
        async throws
    {
        let reader = try DictionaryReaderTests.sample()
        let names = try await reader.keys(ofKind: .name)
        #expect(names.contains("peabody"))
        #expect(!names.contains("icecream"))
        #expect(try await reader.keys(ofKind: .word).contains("icecream"))
        #expect(try await reader.keys(ofKind: .medicine).isEmpty)
    }

    @Test
    internal func `REQ-GEN-14 the spellings of a kind are those of its entries only`()
        async throws
    {
        let reader = try DictionaryReaderTests.sample()
        #expect(try await reader.spellings(ofKind: .name).contains("Peabody"))
        #expect(try await !reader.spellings(ofKind: .name).contains("ice cream"))
        #expect(try await reader.spellings(ofKind: .medicine).isEmpty)
    }

    @Test
    internal func `REQ-GEN-14 the contexts of a kind stand beside its spellings`() async throws {
        let reader = try DictionaryReaderTests.sample()
        for kind in [EntryKind.place, .word] {
            let pairs = try await reader.contexts(ofKind: kind)
            #expect(pairs.map(\.spelling) == (try await reader.spellings(ofKind: kind)))
        }
        #expect(try await reader.contexts(ofKind: .place).contains { !$0.context.isEmpty })
        #expect(try await reader.contexts(ofKind: .word).map(\.context).contains(""))
    }
}
