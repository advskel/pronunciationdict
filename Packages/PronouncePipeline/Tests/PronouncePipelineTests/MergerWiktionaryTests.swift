import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the merge's rules that M9 adds for Wiktionary (D-144, D-146, D-147, D-150).
internal struct MergerWiktionaryTests {
    /// A Wiktionary proper-noun record.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: Its pronunciation.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func properNoun(_ spelling: String, _ ipa: String) throws -> SourcedRecord {
        try MergeFixture.name("wiktionary", spelling, [ipa])
    }

    @Test
    internal func `D-144 a Wiktionary proper noun is a name by the Census or by Wiktionary`()
        throws
    {
        let records = [
            try Self.properNoun("Peabody", "ˈpibədi"),
            try Self.properNoun("Pynchon", "ˈpɪntʃən"),
            try Self.properNoun("Knesset", "ˈknɛsɛt"),
        ]
        let merger = Merger(
            names: MergeFixture.names, wordRanks: [:], personalNames: ["Pynchon"])
        let result = try merger.merge(records)
        #expect(MergeFixture.entry(result, "Peabody", .name) != nil)
        #expect(MergeFixture.entry(result, "Pynchon", .name) != nil)
        #expect(MergeFixture.entry(result, "Knesset", .word) != nil)
        #expect(MergeFixture.entry(result, "Knesset", .name) == nil)
    }

    @Test
    internal func `D-146 capitals win when the other case-aware sources give only them`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "NASA", ["ˈnæsə"]),
            try MergeFixture.word("misaki_gold", "nasa", ["ˈnæsə"]),
            try MergeFixture.word("wiktionary", "NASA", ["ˈnæsə"]),
            try MergeFixture.word("misaki_gold", "US", ["ʌs"]),
            try MergeFixture.word("misaki_gold", "us", ["ʌs"]),
            try MergeFixture.word("wiktionary", "US", ["ˌjuˈɛs"]),
            try MergeFixture.word("wiktionary", "us", ["ʌs"]),
        ])
        #expect(MergeFixture.entry(result, "NASA", .word) != nil)
        #expect(MergeFixture.entry(result, "us", .word) != nil)
    }

    @Test
    internal func `D-146 the pronoun I is written I`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "I", ["aɪ"]),
            try MergeFixture.word("misaki_gold", "i", ["aɪ"]),
        ])
        #expect(MergeFixture.entry(result, "I", .word) != nil)
    }

    @Test
    internal func `D-147 one American pronunciation keeps no part of speech in its note`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.tagged(
                "amepd", "maria", [("ˈmɑɹiə", [.noun, .usage("planets"), .usage("sea")])]),
            try MergeFixture.tagged("amepd", "lead", [("lɛd", [.noun, .usage("metal")])]),
            try MergeFixture.tagged("amepd", "lead", [("lid", [.verb])]),
            try MergeFixture.tagged("misaki_gold", "readable", [("ˈɹidəbəl", [.adjective])]),
        ])
        let maria = try #require(MergeFixture.entry(result, "maria", .word))
        #expect(maria.pronunciations.map(\.note) == ["planets, sea"])
        let lead = try #require(MergeFixture.entry(result, "lead", .word))
        #expect(lead.pronunciations.map(\.note).contains("noun: metal"))
        let readable = try #require(MergeFixture.entry(result, "readable", .word))
        #expect(readable.pronunciations.map(\.note) == [nil])
    }

    @Test
    internal func `D-150 an original joins only an entry with an American pronunciation`() throws {
        let italian = try #require(LanguageTag("it"))
        let alone = try Record(
            spelling: "bruschettine",
            kind: .word,
            pronunciations: [
                RecordPronunciation(ipa: "bruskettine", language: italian, label: .original)
            ]
        )
        let gnocchi = try Record(
            spelling: "gnocchi",
            kind: .word,
            pronunciations: [
                RecordPronunciation(ipa: "ˈɲɔk.ki", language: italian, label: .original)
            ]
        )
        let result = try MergeFixture.merge([
            SourcedRecord(source: PipelineConstants.wiktionary, record: alone),
            SourcedRecord(source: PipelineConstants.wiktionary, record: gnocchi),
            try MergeFixture.word("cmudict", "gnocchi", ["ˈnɑki"]),
        ])
        #expect(MergeFixture.entry(result, "bruschettine", .word) == nil)
        #expect(result.originalsLeftOut == 1)
        let entry = try #require(MergeFixture.entry(result, "gnocchi", .word))
        #expect(entry.pronunciations.map(\.label) == [.american, .original])
    }
}
