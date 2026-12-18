import PronounceFallback
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a saved answer's text (REQ-USR-3).
internal struct SavedAnswerTextTests {
    @Test
    internal func `REQ-USR-3 each engine's records are kept apart and read back`() throws {
        let record = try Record(
            spelling: "Blorf",
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "ˈdʒeɪ ˈblɔɹf")]
        )
        let answers = [
            EngineAnswer(
                source: SourceCode(rawValue: "small-model"), confidence: 0.25, records: [record]),
            EngineAnswer(source: SourceCode(rawValue: "other"), confidence: 0.3, records: [record]),
        ]
        let text = SavedAnswerText.text(of: answers)
        #expect(text.engines == "small-model,other")
        let fallback = Fallback(engines: [])
        let read = SavedAnswerText.answers(from: text.records, query: "blorf", fallback: fallback)
        #expect(read.map(\.source.rawValue) == ["small-model", "other"])
        #expect(read.map(\.records) == [[record], [record]])
        // P-CONF-8: an engine the app does not ship takes the lowest confidence.
        #expect(read.map(\.confidence) == [0.25, 0.25])
    }

    @Test
    internal func `REQ-USR-3 a saved answer that cannot be read counts as none`() throws {
        let fallback = Fallback(engines: [])
        #expect(SavedAnswerText.answers(from: "nope", query: "blorf", fallback: fallback).isEmpty)
        #expect(SavedAnswerText.answers(from: "[]", query: "blorf", fallback: fallback).isEmpty)
        let record = try Record(
            spelling: "Florb",
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "flɔɹb")]
        )
        let other = SavedAnswerText.text(
            of: [
                EngineAnswer(source: SourceCode(rawValue: "x"), confidence: 0.3, records: [record])
            ])
        #expect(
            SavedAnswerText.answers(from: other.records, query: "blorf", fallback: fallback).isEmpty
        )
    }
}
