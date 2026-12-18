import PronounceKit
import Testing

@testable import PronounceFallback

/// Tests of the entries a guess shows (REQ-FB-7).
internal struct GuessEntriesTests {
    @Test
    internal func `REQ-FB-7 a model's pronunciation is a guess, from its engine, unreviewed`()
        throws
    {
        let record = try Record(
            spelling: "Blorf",
            kind: .place,
            pronunciations: [
                .init(ipa: "blɔɹf"),
                .init(ipa: "blɔʁf", language: try #require(LanguageTag("de")), label: .original),
            ],
            context: "Blorf, Ohio")
        let answer = EngineAnswer(
            source: SourceCode(rawValue: "small-model"), confidence: 0.25, records: [record])
        let entries = GuessEntries.entries(from: [answer])
        let entry = try #require(entries.first)
        #expect(entries.count == 1)
        #expect(entry.spelling == "Blorf")
        #expect(entry.kind == .place)
        #expect(entry.context == "Blorf, Ohio")
        #expect(entry.pronunciations.map(\.label) == [.guess, .original])
        #expect(entry.pronunciations.allSatisfy { $0.sources == [answer.source] })
        #expect(entry.pronunciations.allSatisfy { $0.confidence == 0.25 && !$0.reviewed })
    }

    @Test
    internal func `REQ-FB-7 a record without an American pronunciation makes no entry`() throws {
        let original = try #require(LanguageTag("de"))
        let record = try Record(
            spelling: "Blorf",
            kind: .word,
            pronunciations: [.init(ipa: "blɔʁf", language: original, label: .original)]
        )
        let answer = EngineAnswer(
            source: SourceCode(rawValue: "x"), confidence: 0.3, records: [record])
        #expect(GuessEntries.entries(from: [answer]).isEmpty)
    }
}
