import GRDB
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the writer's fixed order: sources of one rank, and keys as SQLite compares them
/// (REQ-DB-5, REQ-DB-7, R1-11).
extension DictionaryWriterTests {
    @Test
    internal func `REQ-DB-7 two sources of one rank are refused (R1-11)`() throws {
        let good = try SampleDictionary.contents()
        let wikipediaRank = try #require(
            good.sources.first { $0.code == SampleDictionary.wikipedia }?.rank)
        let rival = DictionarySource(
            code: SourceCode(rawValue: "rival"),
            name: "Rival",
            rank: wikipediaRank,
            license: "CC0-1.0",
            url: "https://example.org",
            version: "1",
            credit: "Rival"
        )
        #expect(
            try Self.error(writing: good.replacing(sources: good.sources + [rival]))
                == .duplicateRank(wikipediaRank))
        #expect(
            try Self.error(writing: good.replacing(sources: [rival] + good.sources))
                == .duplicateRank(wikipediaRank))
    }

    @Test
    internal func `REQ-DB-5 keys compare by their bytes, as SQLite compares them (R1-11)`()
        throws
    {
        let composed = "p\u{E9}"
        let decomposed = "pe\u{301}"
        let pron = try SampleDictionary.cmudictPron("ˈpibədi", label: .common, note: nil)
        let spec = EntrySpec(
            spelling: composed,
            kind: .word,
            context: "",
            sort: 1,
            keys: [decomposed],
            prons: [pron]
        )
        let mismatched = try SampleDictionary.contents(of: [spec])
            .replacing(searchKeys: [
                SearchKeyRow(key: composed, popularity: 1, display: composed)
            ])
        #expect(try Self.error(writing: mismatched) == .searchKeysDoNotMatch(composed))
        let both = EntrySpec(
            spelling: composed,
            kind: .word,
            context: "",
            sort: 1,
            keys: [composed, decomposed],
            prons: [pron]
        )
        // Two keys that Swift takes for the same text are two rows, as SQLite sees them.
        let twoKeys = try SampleDictionary.contents(of: [both])
            .replacing(searchKeys: [
                SearchKeyRow(key: composed, popularity: 1, display: composed),
                SearchKeyRow(key: decomposed, popularity: 1, display: composed),
            ])
        let queue = try Self.open(try SampleDictionary.written(twoKeys))
        let (entryKeys, searchKeys) = try queue.read { database in
            (
                try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM entry_key"),
                try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM search_key")
            )
        }
        #expect(entryKeys == 2)
        #expect(searchKeys == 2)
    }
}
