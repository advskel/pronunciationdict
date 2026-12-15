import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the Misaki importer, on keys cut from `us_gold.json` and `us_silver.json` (`05` §3,
/// D-101 to D-103, A-6).
internal struct MisakiImporterTests {
    /// The importer's result on the gold fixture.
    ///
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the fixture cannot be read.
    private static func gold() throws -> ImportResult {
        try MisakiImporter(isGold: true).importRows(from: Fixture.data("us_gold.json"), file: "g")
    }

    /// The record of a spelling.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The record.
    /// - Throws: An error when there is no such record.
    private static func record(_ spelling: String) throws -> Record {
        try #require(try gold().records.first { $0.spelling == spelling })
    }

    @Test
    internal func `REQ-IMP-1 strings and tagged values become valid American IPA`() throws {
        let result = try Self.gold()
        #expect(result.rowsRead == 21)
        #expect(try Self.record("Peabody").pronunciations.map(\.ipa) == ["ˈpiˌbɑdi"])
        let read = try Self.record("read").pronunciations
        #expect(read.map(\.ipa) == ["ɹid", "ɹɛd"])
        #expect(read[1].tags.map(\.code) == ["adjective", "past", "past participle", "present"])
        let used = try Self.record("used").pronunciations
        #expect(used.map(\.tags) == [[], [.past]])
    }

    @Test
    internal func `REQ-IMP-1 a null value is skipped`() throws {
        let act = try Self.record("ACT")
        #expect(act.pronunciations.map(\.ipa) == ["ækt"])
        let text = #"{"zzz": null, "kæt": "kˈæt"}"#
        let result = try MisakiImporter(isGold: true).importRows(from: Data(text.utf8), file: "t")
        #expect(result.records.map(\.spelling) == ["kæt"])
    }

    @Test
    internal func `D-102 a gold key is a name only with a capital first and a small letter`() throws
    {
        #expect(try Self.record("Peabody").kind == .name)
        #expect(try Self.record("McDonald").kind == .name)
        #expect(try Self.record("Polish").kind == .name)
        #expect(try Self.record("polish").kind == .word)
        #expect(try Self.record("ASAP").kind == .word)
        #expect(try Self.record("ACT").kind == .word)
        #expect(try Self.record("A").kind == .word)
        #expect(MisakiImporter.isName("O'Brien"))
        #expect(!MisakiImporter.isName("al-Qaeda"))
        #expect(!MisakiImporter.isName(""))
    }

    @Test
    internal func `D-103 a tagged value that reads as DEFAULT adds no tag`() throws {
        #expect(try Self.record("be").pronunciations.map(\.tags) == [[]])
        #expect(try Self.record("ally").pronunciations.map(\.tags) == [[]])
        let compact = try Self.record("compact").pronunciations
        #expect(compact.map(\.tags) == [[], [.verb]])
    }

    @Test
    internal func `D-103 a tagged value of the same sound as DEFAULT adds no tag (R1-33)`() throws {
        // Misaki's NOUN for relaunch differs from DEFAULT only in a secondary stress, which
        // REQ-MRG-2 does not count.
        let relaunch = try Self.record("relaunch").pronunciations
        #expect(relaunch.map(\.ipa) == ["ɹiˈlɔntʃ"])
        #expect(relaunch.map(\.tags) == [[]])
        let text = #"{"aa": {"DEFAULT": "ˈɑbɪt", "NOUN": "ˈɑbət", "VERB": "əbˈɪt"}}"#
        let result = try MisakiImporter(isGold: true).importRows(from: Data(text.utf8), file: "t")
        let record = try #require(result.records.first)
        #expect(record.pronunciations.map(\.ipa) == ["ˈɑbɪt", "əˈbɪt"])
        #expect(record.pronunciations.map(\.tags) == [[], [.verb]])
    }

    @Test
    internal func `D-131 a capital, an apostrophe, and a small letter start a word, not a name`()
        throws
    {
        for key in ["I'm", "A's", "N'awlins"] {
            #expect(try Self.record(key).kind == .word)
        }
        #expect(try Self.record("L'Aquila").kind == .name)
        #expect(try Self.record("O'Fallon").kind == .name)
        for key in ["I'll", "I've", "I’m", "Iʼd", "A`s"] {
            #expect(!MisakiImporter.isName(key))
        }
        for key in ["O'Brien", "D'Angelo", "O’Neil", "Ma'am", "I"] {
            #expect(MisakiImporter.isName(key) == (key != "I"))
        }
    }

    @Test
    internal func `REQ-IMP-2 a tagged value of the wrong type is rejected (R1-37)`() throws {
        let text = #"{"aa": {"DEFAULT": "ˈɑ", "NOUN": 3, "VERB": ["x"]}, "bb": {"NOUN": null}}"#
        let result = try MisakiImporter(isGold: true).importRows(from: Data(text.utf8), file: "t")
        #expect(result.records.map(\.spelling) == ["aa"])
        #expect(result.rejects.map(\.location) == ["aa NOUN", "aa VERB"])
        #expect(result.rejects.allSatisfy { $0.reason == .malformedRow })
    }

    @Test
    internal func `REQ-IMP-2 skipped null values are counted (R1-37)`() throws {
        #expect(try Self.gold().nullsSkipped == 2)
        let text = #"{"aa": null, "bb": {"DEFAULT": "ˈbi", "NOUN": null, "VERB": null}}"#
        let result = try MisakiImporter(isGold: false).importRows(from: Data(text.utf8), file: "t")
        #expect(result.nullsSkipped == 3)
        #expect(result.rejects.isEmpty)
    }

    @Test
    internal func `D-103 when DEFAULT is rejected the stressed form keeps its tag`() throws {
        let result = try Self.gold()
        #expect(try Self.record("couldn't").pronunciations.map(\.tags) == [[.stressed]])
        #expect(result.rejects.contains { $0.location == "couldn't DEFAULT" })
        #expect(result.rejects.contains { $0.location == "hmm DEFAULT" })
    }

    @Test
    internal func `D-101 silver's keys are words in small letters`() throws {
        let result = try MisakiImporter(isGold: false).importRows(
            from: Fixture.data("us_silver.json"), file: "s")
        #expect(result.records.map(\.spelling) == ["abalienated", "abated", "peabody"])
        #expect(result.records.allSatisfy { $0.kind == .word })
        let caps = try MisakiImporter(isGold: false).importRows(
            from: Data(#"{"Kæt": "kˈæt"}"#.utf8), file: "t")
        #expect(caps.records.map(\.spelling) == ["kæt"])
        #expect(caps.records.map(\.kind) == [.word])
    }

    @Test
    internal func `A-6 the check lists values with a flap and no t in their spelling`() throws {
        #expect(try Self.gold().flapsWithoutT.isEmpty)
        // R1-3: the flap symbols are the reader's own.
        for flap in MisakiReader.flapSymbols {
            let entry = #"{"lad": "lˈæ\#(flap)əɹ"}"#
            let found = try MisakiImporter(isGold: false).importRows(
                from: Data(entry.utf8), file: "t")
            #expect(found.flapsWithoutT == ["lad\tDEFAULT\tlˈæ\(flap)əɹ"])
        }
        let text = #"{"ladder": "lˈæɾəɹ", "butter": "bˈʌɾəɹ"}"#
        let result = try MisakiImporter(isGold: false).importRows(from: Data(text.utf8), file: "t")
        #expect(result.flapsWithoutT == ["ladder\tDEFAULT\tlˈæɾəɹ"])
    }

    @Test
    internal func `REQ-IMP-2 an unknown tag, a bad value, or a British symbol is rejected`() throws
    {
        let text = #"{"aa": {"DEFAULT": "ˈɑ", "XX": "ˈɑ"}, "bb": 3, "cc": "kˈɒt"}"#
        let result = try MisakiImporter(isGold: true).importRows(from: Data(text.utf8), file: "t")
        #expect(
            result.rejects.map(\.reason) == [
                .unknownTag("XX"), .malformedRow, .notation(.britishOnlySymbol("ɒ")),
            ])
        #expect(result.rejects[2].reason.symbol == "ɒ")
        #expect(throws: PipelineError.self) {
            try MisakiImporter(isGold: true).importRows(from: Data("[1]".utf8), file: "t")
        }
    }
}
