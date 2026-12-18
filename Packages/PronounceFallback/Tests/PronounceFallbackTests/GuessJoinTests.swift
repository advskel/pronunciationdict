import PronounceKit
import Testing

@testable import PronounceFallback

/// Tests of joining the engines' answers into one card (REQ-FB-6, D-268).
internal struct GuessJoinTests {
    /// One engine's answer of one record.
    ///
    /// - Parameters:
    ///   - code: The engine.
    ///   - confidence: Its confidence alone.
    ///   - ipa: The pronunciation.
    ///   - kind: The kind.
    ///   - context: The context.
    /// - Returns: The answer.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func answer(
        _ code: SourceCode,
        _ confidence: Double,
        _ ipa: String,
        kind: EntryKind,
        context: String
    ) throws -> EngineAnswer {
        let record = try Record(
            spelling: "Leominster",
            kind: kind,
            pronunciations: [.init(ipa: ipa, reviewed: false)],
            context: context
        )
        return EngineAnswer(source: code, confidence: confidence, records: [record])
    }

    /// One engine's answer of one word.
    ///
    /// - Parameters:
    ///   - code: The engine.
    ///   - confidence: Its confidence alone.
    ///   - ipa: The pronunciation.
    /// - Returns: The answer.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func word(_ code: SourceCode, _ confidence: Double, _ ipa: String) throws
        -> EngineAnswer
    {
        try answer(code, confidence, ipa, kind: .word, context: "")
    }

    @Test
    internal func `D-268 two answers make one card, Apple's kind and context, small first`()
        throws
    {
        let small = try Self.word(SmallModelEngine.code, 0.25, "ˈliəmɪnstɚ")
        let apple = try Self.answer(
            AppleModelEngine.code,
            0.30,
            "ˈlɛmɪnstɚ",
            kind: .place,
            context: "Leominster, Massachusetts"
        )
        let entries = GuessEntries.entries(from: [small, apple])
        let entry = try #require(entries.first)
        #expect(entries.count == 1)
        #expect(entry.kind == .place)
        #expect(entry.context == "Leominster, Massachusetts")
        #expect(entry.pronunciations.map(\.ipa) == ["ˈliəmɪnstɚ", "ˈlɛmɪnstɚ"])
        #expect(entry.pronunciations.map(\.sources) == [[small.source], [apple.source]])
        #expect(entry.pronunciations.map(\.confidence) == [0.25, 0.30])
    }

    @Test
    internal func `REQ-FB-6 the same answer is one pronunciation with both sources, P-CONF-7`()
        throws
    {
        let small = try Self.word(SmallModelEngine.code, 0.25, "ˈlɛmɪnˌstɚ")
        let apple = try Self.word(AppleModelEngine.code, 0.30, "ˈlɛmɪnstɚ")
        let entry = try #require(GuessEntries.entries(from: [small, apple]).first)
        #expect(entry.kind == .word)
        #expect(entry.pronunciations.map(\.ipa) == ["ˈlɛmɪnˌstɚ"])
        #expect(entry.pronunciations.first?.sources == [small.source, apple.source])
        #expect(entry.pronunciations.first?.confidence == 0.35)
        #expect(entry.pronunciations.first?.label == .guess)
    }

    @Test
    internal func `D-268 Apple's answer alone makes the card`() throws {
        let apple = try Self.answer(
            AppleModelEngine.code, 0.30, "ˈlɛmɪnstɚ", kind: .name, context: "")
        let entry = try #require(GuessEntries.entries(from: [apple]).first)
        #expect(entry.kind == .name)
        #expect(entry.pronunciations.map(\.sources) == [[apple.source]])
        #expect(GuessEntries.entries(from: []).isEmpty)
    }
}
