import Foundation
import PronounceFallback
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a saved answer's text (REQ-USR-3, D-284).
internal struct SavedAnswerTextTests {
    /// A record of the made-up word *Blorf*.
    ///
    /// - Parameter spelling: Its spelling.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a broken rule.
    private static func record(_ spelling: String = "Blorf") throws -> Record {
        try Record(
            spelling: spelling,
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "ˈdʒeɪ ˈblɔɹf")]
        )
    }

    /// A source code.
    ///
    /// - Parameter code: Its text.
    /// - Returns: The code.
    private static func source(_ code: String) -> SourceCode {
        SourceCode(rawValue: code)
    }

    @Test
    internal func `REQ-USR-3 each engine's records are kept apart and read back`() throws {
        let record = try Self.record()
        let answers = [
            EngineAnswer(source: Self.source("small-model"), confidence: 0.25, records: [record]),
            EngineAnswer(source: Self.source("other"), confidence: 0.3, records: [record]),
        ]
        let text = SavedAnswerText.text(
            of: answers, asked: [Self.source("small-model"), Self.source("other")])
        #expect(text.engines == "small-model,other")
        let fallback = Fallback(engines: [])
        let read = try #require(
            SavedAnswerText.answer(
                from: text.records, engines: text.engines, query: "blorf", fallback: fallback))
        #expect(read.answers.map(\.source.rawValue) == ["small-model", "other"])
        #expect(read.answers.map(\.records) == [[record], [record]])
        // P-CONF-8: an engine the app does not ship takes the lowest confidence.
        #expect(read.answers.map(\.confidence) == [0.25, 0.25])
        #expect(read.asked == [Self.source("small-model"), Self.source("other")])
    }

    @Test
    internal func `D-284 an engine that was asked and gave nothing is kept, with no records`()
        throws
    {
        let record = try Self.record()
        let answers = [
            EngineAnswer(source: Self.source("small-model"), confidence: 0.25, records: [record])
        ]
        let text = SavedAnswerText.text(
            of: answers, asked: [Self.source("small-model"), Self.source("apple-model")])
        #expect(text.engines == "small-model,apple-model")
        let kept = try JSONDecoder().decode(
            [SavedEngineRecords].self, from: Data(text.records.utf8))
        #expect(kept.map(\.engine) == ["small-model", "apple-model"])
        #expect(kept.map(\.records.count) == [1, 0])
        let read = try #require(
            SavedAnswerText.answer(
                from: text.records,
                engines: text.engines,
                query: "blorf",
                fallback: Fallback(engines: [])
            ))
        #expect(read.answers.map(\.source.rawValue) == ["small-model"])
        #expect(read.asked == [Self.source("small-model"), Self.source("apple-model")])
    }

    @Test
    internal func `D-284 an engine that answered counts as asked, whatever the list says`()
        throws
    {
        let answers = [
            EngineAnswer(
                source: Self.source("other"), confidence: 0.3, records: [try Self.record()])
        ]
        let text = SavedAnswerText.text(of: answers, asked: [])
        #expect(text.engines == "other")
        // An answer saved before D-284 names its engines only in the `engines` column, and
        // one of them may have no entry among the records.
        let read = try #require(
            SavedAnswerText.answer(
                from: text.records,
                engines: "other,gone",
                query: "blorf",
                fallback: Fallback(engines: [])
            ))
        #expect(read.asked == [Self.source("other"), Self.source("gone")])
    }

    @Test
    internal func `REQ-USR-3 a saved answer that cannot be read counts as none`() throws {
        let fallback = Fallback(engines: [])
        #expect(
            SavedAnswerText.answer(from: "nope", engines: "x", query: "blorf", fallback: fallback)
                == nil)
        #expect(
            SavedAnswerText.answer(from: "[]", engines: "x", query: "blorf", fallback: fallback)
                == nil)
        let other = SavedAnswerText.text(
            of: [
                EngineAnswer(
                    source: Self.source("x"), confidence: 0.3, records: [try Self.record("Florb")])
            ],
            asked: [Self.source("x")]
        )
        #expect(
            SavedAnswerText.answer(
                from: other.records, engines: other.engines, query: "blorf", fallback: fallback)
                == nil)
        // An answer in which every asked engine gave nothing shows nothing.
        let silent = SavedAnswerText.text(of: [], asked: [Self.source("x")])
        #expect(
            SavedAnswerText.answer(
                from: silent.records, engines: silent.engines, query: "blorf", fallback: fallback)
                == nil)
    }
}
