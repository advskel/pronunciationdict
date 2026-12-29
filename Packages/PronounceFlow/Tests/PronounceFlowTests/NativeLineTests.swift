import Foundation
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a card's native line and of what VoiceOver reads of it (REQ-UI-11, REQ-A11Y-1, D-472
/// to D-474).
internal struct NativeLineTests {
    /// The marks that keep a spelling in its place in the line.
    private static let isolates: Set<Character> = ["\u{2068}", "\u{2069}"]

    /// The first card of a name in the fixture dictionary.
    ///
    /// - Parameter key: The name's search key.
    /// - Returns: The card.
    /// - Throws: An error when the fixture has no such card.
    private static func card(_ key: String) async throws -> EntryCard {
        try #require(try await CardBuilderTests.fixtureCards(key).first)
    }

    /// A native line's text without the marks that set its direction.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The text.
    private static func text(_ pronunciation: CardPronunciation) -> String {
        String(DisplayTexts.nativeLine(of: pronunciation).characters)
            .filter { !isolates.contains($0) }
    }

    /// An original-language pronunciation made of native forms.
    ///
    /// - Parameters:
    ///   - language: The language's code.
    ///   - natives: The forms.
    /// - Returns: The pronunciation.
    /// - Throws: An error if the code is not a language tag.
    private static func line(_ language: String, _ natives: [NativeForm]) throws
        -> CardPronunciation
    {
        CardPronunciation(
            label: .original,
            ipa: natives.first?.ipa ?? "",
            respelling: nil,
            americanIPA: nil,
            language: try #require(LanguageTag(language)),
            note: nil,
            sources: [],
            sourceNames: [],
            references: [],
            flags: [],
            natives: natives
        )
    }

    @Test
    internal func `REQ-UI-11 a language has one line, its spellings joined by commas`() async throws
    {
        let wei = try await Self.card("wei")
        #expect(wei.originals.count == 1)
        let line = try #require(wei.originals.first)
        #expect(DisplayTexts.nativeLabel(of: line) == "Chinese (original)")
        #expect(Self.text(line) == "魏, 韦 (韋), 伟 (偉)")
        #expect(line.flags.isEmpty)
        #expect(!wei.saysMore)
    }

    @Test
    internal func `D-474 Chinese characters are drawn in the script they are in`() async throws {
        let line = try #require(try await Self.card("wei").originals.first)
        let drawn = DisplayTexts.nativeLine(of: line)
        let languages = drawn.runs.compactMap { run in
            run.languageIdentifier.map { language in
                [
                    language,
                    String(drawn[run.range].characters).filter { !Self.isolates.contains($0) },
                ]
            }
        }
        #expect(
            languages == [
                ["zh-Hans", "魏"], ["zh-Hans", "韦"], ["zh-Hant", "韋"], ["zh-Hans", "伟"],
                ["zh-Hant", "偉"],
            ])
    }

    @Test
    internal func `REQ-UI-11 a sound follows its spelling, and an Arabic one keeps its place`()
        async throws
    {
        let hakim = try await Self.card("hakim")
        let line = try #require(hakim.originals.first)
        #expect(Self.text(line) == "حكيم ħaˈkiːm")
        let drawn = DisplayTexts.nativeLine(of: line)
        #expect(String(drawn.characters).hasPrefix("\u{2068}حكيم\u{2069} "))
        #expect(hakim.saysMore)
        #expect(line.flags == [.mayBeWrong])
    }

    @Test
    internal func `D-473 a name of which only the language is known says so`() async throws {
        let strapac = try await Self.card("strapac")
        let line = try #require(strapac.originals.first)
        #expect(DisplayTexts.nativeLabel(of: line) == "Slovak name")
        #expect(DisplayTexts.nativeLine(of: line).characters.isEmpty)
        #expect(DisplayTexts.spokenNativeParts(of: line).isEmpty)
        #expect(!strapac.saysMore)
    }

    @Test
    internal func `REQ-A11Y-1 a spelling is read in its language, and its sound as IPA`()
        async throws
    {
        let line = try #require(try await Self.card("hakim").originals.first)
        let parts = DisplayTexts.spokenNativeParts(of: line)
        #expect(parts.map { String($0.characters) } == ["حكيم", "IPA, ħaˈkiːm"])
        #expect(parts.first?.languageIdentifier == "ar")
        #expect(parts.last?.languageIdentifier == nil)
    }

    @Test
    internal func `REQ-A11Y-1 a Chinese name's traditional form is an element of its own (R8-38)`()
        async throws
    {
        // D-474: the voice reads the simplified and the traditional characters as they are drawn.
        let line = try #require(try await Self.card("wei").originals.first)
        let parts = DisplayTexts.spokenNativeParts(of: line)
        #expect(parts.map { String($0.characters) } == ["魏", "韦", "韋", "伟", "偉"])
        #expect(
            parts.map(\.languageIdentifier)
                == ["zh-Hans", "zh-Hans", "zh-Hant", "zh-Hans", "zh-Hant"])
        // The traditional form comes before the sound of its spelling.
        let sounded = try Self.line(
            "zh", [NativeForm(spelling: NativeSpelling("韦", traditional: "韋"), ipa: "weɪ̯˧˥")])
        let sounds = DisplayTexts.spokenNativeParts(of: sounded)
        #expect(sounds.map { String($0.characters) } == ["韦", "韋", "IPA, weɪ̯˧˥"])
        #expect(sounds.map(\.languageIdentifier) == ["zh-Hans", "zh-Hant", nil])
    }

    @Test
    internal func `REQ-A11Y-1 what is read marks each spelling as the visible line does (R8-38)`()
        throws
    {
        // Chinese in two scripts, and Cantonese, which is written in them too: the same marks.
        for language in ["zh", "yue"] {
            let line = try Self.line(
                language,
                [NativeForm(spelling: NativeSpelling("韦", traditional: "韋"), ipa: "weɪ̯˧˥")])
            let spoken = DisplayTexts.spokenNativeParts(of: line).compactMap(\.languageIdentifier)
            let drawn = DisplayTexts.nativeLine(of: line).runs.compactMap(\.languageIdentifier)
            #expect(!spoken.isEmpty && spoken == drawn, "\(language): \(spoken) and \(drawn)")
        }
    }

    @Test
    internal func `REQ-A11Y-1 two forms of one sound are two elements each, equal in text (R8-38)`()
        throws
    {
        // 安倍 and 安部 are both said a̠be̞. Read as two equal elements, so the screen must
        // identify an element by its place, as the gate's test of the view holds.
        let line = try Self.line(
            "ja",
            [
                NativeForm(spelling: NativeSpelling("安倍"), ipa: "a̠be̞"),
                NativeForm(spelling: NativeSpelling("安部"), ipa: "a̠be̞"),
            ])
        let parts = DisplayTexts.spokenNativeParts(of: line)
        #expect(parts.map { String($0.characters) } == ["安倍", "IPA, a̠be̞", "安部", "IPA, a̠be̞"])
        #expect(parts[1] == parts[3])
        #expect(parts.map(\.languageIdentifier) == ["ja", nil, "ja", nil])
    }

    @Test
    internal func `REQ-UI-14 a native form changes nothing that is copied`() async throws {
        let wei = try await Self.card("wei")
        #expect(!DisplayTexts.copiedLine(of: wei).contains("魏"))
    }
}
