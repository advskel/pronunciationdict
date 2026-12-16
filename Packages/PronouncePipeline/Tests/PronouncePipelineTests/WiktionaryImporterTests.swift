import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the Wiktionary importer on lines cut from the real extract (`05` §3, D-139 to D-151).
internal struct WiktionaryImporterTests {
    /// The import of the fixture, made once.
    private static let result: Result<ImportResult, PipelineError> = Result {
        () throws(PipelineError) in
        try WiktionaryImporter().importRows(
            at: Fixture.folder.appendingPathComponent("wiktionary.jsonl.gz"), file: "wiktionary")
    }

    /// The record of a spelling and kind.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    /// - Returns: The record, or nil.
    /// - Throws: `PipelineError` when the import failed.
    private static func record(_ spelling: String, _ kind: EntryKind = .word) throws -> Record? {
        try result.get().records.first { $0.spelling == spelling && $0.kind == kind }
    }

    /// The American pronunciations of a spelling.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: Their IPA.
    /// - Throws: `PipelineError` when the import failed.
    private static func american(_ spelling: String) throws -> [String] {
        try record(spelling)?.pronunciations.filter(\.language.isAmericanEnglish).map(\.ipa) ?? []
    }

    /// The reasons logged for a spelling's rows.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The reasons.
    /// - Throws: `PipelineError` when the import failed.
    private static func reasons(_ spelling: String) throws -> [String] {
        try result.get()
            .rejects
            .filter { $0.location.hasPrefix(spelling + " ") }
            .map(\.reason.description)
    }

    @Test
    internal func `REQ-IMP-1 delulu, rizz, and gnocchi get American pronunciations`() throws {
        #expect(try Self.american("delulu") == ["dɪˈlulu"])
        #expect(try Self.american("rizz") == ["ɹɪz"])
        #expect(try Self.american("gnocchi").contains("ˈnjoʊki"))
    }

    @Test
    internal func `A-8 a borrowed word with a source entry gets its original`() throws {
        let gnocchi = try #require(try Self.record("gnocchi"))
        let original = try #require(gnocchi.pronunciations.first { !$0.language.isAmericanEnglish })
        #expect(original.ipa == "ˈɲɔk.ki")
        #expect(original.language.code == "it")
        #expect(original.label == .original)
        // D-149: Japanese gives only a phonetic form, which is taken.
        let karaoke = try #require(try Self.record("karaoke"))
        #expect(karaoke.pronunciations.contains { $0.language.code == "ja" })
    }

    @Test
    internal func `D-148 a borrowing from another word or a later etymology gives none`() throws {
        // tomato < Spanish tomate is another word; pie's Hindi link is in a later etymology.
        let tomato = try #require(try Self.record("tomato"))
        let tomatoIsAmerican = tomato.pronunciations.allSatisfy(\.language.isAmericanEnglish)
        #expect(tomatoIsAmerican)
        let pie = try #require(try Self.record("pie"))
        let pieIsAmerican = pie.pronunciations.allSatisfy(\.language.isAmericanEnglish)
        #expect(pieIsAmerican)
    }

    @Test
    internal func `D-141 a British transcription is refused, and (ɹ) after a vowel is ɹ`() throws {
        #expect(try Self.reasons("gnosis").contains("another accent, vowel pair əʊ (D-198)"))
        let livre = try Self.american("livre")
        #expect(livre.contains("ˈlivɚ"))
        #expect(!livre.contains("ˈlivə"))
    }

    @Test
    internal func `D-198 the log names the evidence of another accent`() throws {
        let gnosis = try #require(
            try Self.result.get().rejects.first { $0.location.hasPrefix("gnosis ") })
        #expect(gnosis.reason == .britishTranscription(.vowelPair("əʊ")))
        #expect(
            gnosis.logLine.split(separator: "\t").dropFirst().first
                == "another accent, vowel pair əʊ (D-198)")
        #expect(gnosis.reason.symbol == "əʊ")
        let cyprus = RejectReason.britishTranscription(.missingR("Northern"))
        #expect(cyprus.description == "another accent, no r sound (D-141)")
        #expect(cyprus.symbol == nil)
    }

    @Test
    internal func `D-140 a noted untagged pronunciation and a dated one are skipped`() throws {
        let month = try Self.american("month")
        #expect(!month.contains("mʊnt"))
        #expect(try Self.reasons("helicopter").contains { $0.hasPrefix("skipped qualifier") })
    }

    @Test
    internal func `D-142 an affix is skipped, and a heteronym is tagged`() throws {
        #expect(try Self.record("-ity") == nil)
        #expect(try Self.reasons("-ity").contains("affix (D-142)"))
        let repeated = try #require(try Self.record("repeat"))
        #expect(repeated.pronunciations.contains { !$0.tags.isEmpty })
        let rizz = try #require(try Self.record("rizz"))
        let rizzIsUntagged = rizz.pronunciations.allSatisfy(\.tags.isEmpty)
        #expect(rizzIsUntagged)
    }

    @Test
    internal func `D-144 proper nouns are names, and Wiktionary's personal names are listed`()
        throws
    {
        #expect(try Self.record("Knesset", .name) != nil)
        #expect(try Self.record("December", .name) != nil)
        let personalNames = try Self.result.get().personalNames
        #expect(!personalNames.contains("Knesset"))
        // *Pynchon* is in "English surnames".
        #expect(personalNames.contains("Pynchon"))
    }

    @Test
    internal func `D-152 hour, an unmarked aʊɚ, takes its stress`() throws {
        #expect(try Self.american("hour").contains("ˈaʊɚ"))
    }
}
