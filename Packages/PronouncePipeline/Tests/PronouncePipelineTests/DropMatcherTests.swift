import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what the drop list removes from the merge (REQ-MRG-10, D-188, D-208).
internal struct DropMatcherTests {
    /// Wiktionary's Italian pronunciation of *gnocchi*: the language's code and the text.
    private static let italian = (language: "it", ipa: "ˈɲɔk.ki")

    /// The records of *gnocchi*: Wiktionary's three American pronunciations and its Italian
    /// one, CMUdict's two, and Moby's one, a form of Wiktionary's second.
    ///
    /// - Returns: The records.
    /// - Throws: An error for a bad record.
    private static func gnocchi() throws -> [SourcedRecord] {
        let american = ["ˈnjoʊki", "ɡəˈnɑktʃi", "ˈɡnɑktʃi"]
        return [
            try MergeFixture.borrowed("wiktionary", "gnocchi", .word, american, original: italian),
            try MergeFixture.word("cmudict", "gnocchi", ["ˈnjoʊki", "ˈnoʊki"]),
            // The same sound as ɡəˈnɑktʃi in other letters (D-112).
            try MergeFixture.word("moby", "gnocchi", ["ɡɪˈnɑktʃi"]),
        ]
    }

    /// A row of a drop list for the word *gnocchi*.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - source: The source that gives it.
    ///   - language: Its language.
    /// - Returns: The row's first six columns.
    private static func row(
        _ ipa: String, _ source: String, language: String = "en-US"
    ) -> [String] {
        ["gnocchi", "word", "", language, ipa, source]
    }

    /// Whether a merge with these rows fails at a row's line with a reason.
    ///
    /// - Parameters:
    ///   - rows: The drop list's rows.
    ///   - records: The records.
    ///   - line: The line of the row that fails.
    ///   - text: A part of the reason.
    /// - Returns: True when the merge fails so.
    private static func fails(
        _ rows: [[String]], on records: [SourcedRecord], line: Int, saying text: String
    ) -> Bool {
        do throws(PipelineError) {
            _ = try MergeFixture.merge(records, dropping: rows)
            return false
        } catch {
            guard case .invalidRecord("data/drops.tsv", line, let reason) = error else {
                return false
            }
            return reason.contains(text)
        }
    }

    @Test
    internal func `REQ-MRG-10 a row removes its pronunciation from every source that gives it`()
        throws
    {
        let result = try MergeFixture.merge(
            try Self.gnocchi(), dropping: [Self.row("ɡəˈnɑktʃi", "wiktionary")])
        let entry = try #require(MergeFixture.entry(result, "gnocchi", .word))
        // D-208: Moby's form of the same sound goes with Wiktionary's; nothing else does.
        #expect(entry.pronunciations.map(\.ipa) == ["ˈnjoʊki", "ˈɡnɑktʃi", "ˈnoʊki", "ˈɲɔk.ki"])
        #expect(entry.pronunciations.allSatisfy { !$0.sources.contains(PipelineConstants.moby) })
        let drop = try #require(result.dropped.first)
        #expect(result.dropped.count == 1)
        #expect(drop.row.ipa == "ɡəˈnɑktʃi" && drop.row.line == 2)
        // REQ-OUT-2: every source it came from, in rank order, and every text removed.
        #expect(drop.sources.map(\.rawValue) == ["wiktionary", "moby"])
        #expect(drop.texts == ["ɡəˈnɑktʃi", "ɡɪˈnɑktʃi"])
        #expect(!drop.leftNothing)
        // Without a row, the merge keeps it (D-7).
        let kept = try MergeFixture.merge(try Self.gnocchi())
        #expect(kept.dropped.isEmpty)
        #expect(MergeFixture.entry(kept, "gnocchi", .word)?.pronunciations.count == 5)
    }

    @Test
    internal func `D-208 a row removes an original by its language and its text`() throws {
        let result = try MergeFixture.merge(
            try Self.gnocchi(), dropping: [Self.row("ˈɲɔk.ki", "wiktionary", language: "it")])
        let entry = try #require(MergeFixture.entry(result, "gnocchi", .word))
        let isAmericanOnly = entry.pronunciations.allSatisfy(\.language.isAmericanEnglish)
        #expect(isAmericanOnly)
        #expect(entry.pronunciations.count == 4)
        #expect(result.dropped.map(\.texts) == [["ˈɲɔk.ki"]])
        // The same text in another language is another pronunciation.
        let french = [Self.row("ˈɲɔk.ki", "wiktionary", language: "fr")]
        let reason = "wiktionary does not give the word gnocchi the fr pronunciation"
        #expect(Self.fails(french, on: try Self.gnocchi(), line: 2, saying: reason))
    }

    @Test
    internal func `REQ-MRG-10 an entry left with no pronunciation is not made`() throws {
        let records = [
            try MergeFixture.word("moby", "Gerhard Jahn", ["ˈjɑn ɡhɛɹhɑɹt"]),
            try MergeFixture.word("moby", "zebra", ["ˈzibɹə"]),
        ]
        let row = ["Gerhard Jahn", "word", "", "en-US", "ˈjɑn ɡhɛɹhɑɹt", "moby"]
        let result = try MergeFixture.merge(records, dropping: [row])
        #expect(result.entries.map(\.entry.spelling) == ["zebra"])
        #expect(result.searchKeys.map(\.key) == ["zebra"])
        #expect(result.dropped.map(\.leftNothing) == [true])
        #expect(result.originalsLeftOut == 0)
    }

    @Test
    internal func `D-150 an entry left with only an original is left out and counted`() throws {
        let american = ["ɡəˈnɑktʃi", "ˈɡnɑktʃi"]
        let records = [
            try MergeFixture.borrowed(
                "wiktionary", "gnocchi", .word, american, original: Self.italian)
        ]
        let rows = [Self.row("ɡəˈnɑktʃi", "wiktionary"), Self.row("ˈɡnɑktʃi", "wiktionary")]
        let result = try MergeFixture.merge(records, dropping: rows)
        #expect(result.entries.isEmpty)
        #expect(result.originalsLeftOut == 1)
        // Neither row alone leaves nothing; the original is still there after both.
        #expect(result.dropped.map(\.leftNothing) == [false, false])
        #expect(result.dropped.map(\.row.ipa) == ["ɡəˈnɑktʃi", "ˈɡnɑktʃi"])
    }

    @Test
    internal func `D-208 a row that matches nothing fails the build with its line`() throws {
        let records = try Self.gnocchi()
        let good = Self.row("ˈɡnɑktʃi", "wiktionary")
        // No entry: another spelling, another kind, or a context no record has.
        let absent = [
            ["gnocchetti", "word", "", "en-US", "ˈɡnɑktʃi", "wiktionary"],
            ["gnocchi", "name", "", "en-US", "ˈɡnɑktʃi", "wiktionary"],
            ["gnocchi", "topic", "Gnocchi", "en-US", "ˈɡnɑktʃi", "wiktionary"],
        ]
        for row in absent {
            #expect(Self.fails([good, row], on: records, line: 3, saying: "no source gives the"))
        }
        // The entry is there, but the named source does not give the exact text: another source
        // gives it, the source gives another form of the sound, or nobody gives it.
        let stale = [
            Self.row("ˈnoʊki", "wiktionary"), Self.row("ɡɪˈnɑktʃi", "wiktionary"),
            Self.row("ˈnɑki", "cmudict"),
        ]
        for row in stale {
            #expect(Self.fails([row], on: records, line: 2, saying: "does not give the word"))
        }
        #expect(Self.fails([good], on: [], line: 2, saying: "no source gives the word gnocchi"))
    }

    @Test
    internal func `D-208 a row whose sound is an override line's fails the build`() throws {
        let records =
            try Self.gnocchi() + [try MergeFixture.word("override", "gnocchi", ["ˈnjoʊki"])]
        let reason = "ˈnjoʊki is an override line's pronunciation of the word gnocchi"
        #expect(Self.fails([Self.row("ˈnjoʊki", "cmudict")], on: records, line: 2, saying: reason))
        // Another pronunciation of an entry with an override line is dropped as any other.
        let result = try MergeFixture.merge(records, dropping: [Self.row("ˈnoʊki", "cmudict")])
        let entry = try #require(MergeFixture.entry(result, "gnocchi", .word))
        #expect(entry.pronunciations.first?.sources.first == .override)
        #expect(!entry.pronunciations.map(\.ipa).contains("ˈnoʊki"))
    }

    @Test
    internal func `REQ-PIPE-2 drops are the same in any order of rows and of records`() throws {
        let records =
            try Self.gnocchi() + [try MergeFixture.word("moby", "Gerhard Jahn", ["ˈjɑn ɡhɛɹhɑɹt"])]
        let rows = [
            Self.row("ˈɡnɑktʃi", "wiktionary"), Self.row("ɡəˈnɑktʃi", "wiktionary"),
            ["Gerhard Jahn", "word", "", "en-US", "ˈjɑn ɡhɛɹhɑɹt", "moby"],
        ]
        let result = try MergeFixture.merge(records, dropping: rows)
        #expect(
            result.dropped.map(\.row.ipa) == ["ˈjɑn ɡhɛɹhɑɹt", "ɡəˈnɑktʃi", "ˈɡnɑktʃi"])
        #expect(
            MergeFixture.entry(result, "gnocchi", .word)?.pronunciations.map(\.ipa)
                == ["ˈnjoʊki", "ˈnoʊki", "ˈɲɔk.ki"])
        let other = try MergeFixture.merge(records.reversed(), dropping: rows.reversed())
        #expect(other.entries == result.entries && other.searchKeys == result.searchKeys)
        // What was dropped differs only in the rows' lines.
        #expect(other.dropped.map(\.row.ipa) == result.dropped.map(\.row.ipa))
        #expect(other.dropped.map(\.sources) == result.dropped.map(\.sources))
        #expect(other.dropped.map(\.texts) == result.dropped.map(\.texts))
    }

    @Test
    internal func `D-189 a row names the entry in capitals only or with accents by its spelling`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "sob", ["sɑb", "sɔb"]),
            try MergeFixture.word("wiktionary", "SOB", ["ˌɛsoʊˈbi", "ˈsɔbi"]),
            try MergeFixture.word("wiktionary", "expose", ["ɪkˈspoʊz", "ɪkˈspoʊs"]),
            try MergeFixture.word("wiktionary", "exposé", ["ˌɛkspoʊˈzeɪ", "ˌɛkspoʊˈseɪ"]),
        ]
        let rows = [
            ["SOB", "word", "", "en-US", "ˈsɔbi", "wiktionary"],
            ["sob", "word", "", "en-US", "sɔb", "misaki_gold"],
            ["exposé", "word", "", "en-US", "ˌɛkspoʊˈseɪ", "wiktionary"],
            ["expose", "word", "", "en-US", "ɪkˈspoʊs", "wiktionary"],
        ]
        let result = try MergeFixture.merge(records, dropping: rows)
        let ipa = { (spelling: String) in
            MergeFixture.entry(result, spelling, .word)?.pronunciations.map(\.ipa)
        }
        #expect(ipa("sob") == ["sɑb"])
        #expect(ipa("SOB") == ["ˌɛs oʊ ˈbi"])
        #expect(ipa("expose") == ["ɪkˈspoʊz"])
        #expect(ipa("exposé") == ["ˌɛkspoʊˈzeɪ"])
        // The row's spelling names the entry: the small-letter word has no ˈsɔbi.
        let wrong = [["sob", "word", "", "en-US", "ˈsɔbi", "wiktionary"]]
        #expect(
            Self.fails(wrong, on: records, line: 2, saying: "wiktionary does not give the word sob")
        )
    }
    @Test
    internal func `D-215 a row removes every form the merge would join with its own`() throws {
        // ˈtɛləpɔɹt and tɛləˈpɔɹt are not the same, but each is the same as ˈtɛləˈpɔɹt, so the
        // merge joins all three and a row naming one removes them all (D-208).
        let records = [
            try MergeFixture.word("misaki_gold", "teleport", ["ˈtɛləpɔɹt"]),
            try MergeFixture.word("cmudict", "teleport", ["ˈtɛləˈpɔɹt", "ˈtɛləfoʊn"]),
            try MergeFixture.word("moby", "teleport", ["tɛləˈpɔɹt"]),
        ]
        let row = ["teleport", "word", "", "en-US", "tɛləˈpɔɹt", "moby"]
        let result = try MergeFixture.merge(records, dropping: [row])
        let entry = try #require(MergeFixture.entry(result, "teleport", .word))
        #expect(entry.pronunciations.map(\.ipa) == ["ˈtɛləfoʊn"])
    }
}
