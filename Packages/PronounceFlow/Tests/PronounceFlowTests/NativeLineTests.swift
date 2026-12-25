import Foundation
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
    internal func `REQ-UI-14 a native form changes nothing that is copied`() async throws {
        let wei = try await Self.card("wei")
        #expect(!DisplayTexts.copiedLine(of: wei).contains("魏"))
    }
}
