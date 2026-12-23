import Testing

/// Tests of a card's tags and of the sizes of its texts (REQ-UI-27, D-440, D-441).
extension AppLookRulesTests {
    /// The files that draw a card, and a favorite's row, which looks like one.
    private static let cardFiles = [
        "CardNamesView", "CardSourcesScreen", "EntryCardView", "FavoritesScreen", "NamesLineView",
        "OtherSoundRow", "OtherSoundsView", "PronunciationMarks", "PronunciationRow",
        "SpellingText", "TagLineView", "TagView",
    ]

    /// What draws text bold, or half so, in SwiftUI: a weight, or a font that has one.
    private static let boldMarks = [".bold", ".semibold", ".weight(", ".headline", ".heavy"]

    @Test
    internal func `REQ-UI-27 a tag is text and a border in the accent color, with no fill (D-440)`()
        throws
    {
        // The accent's contrast with every background is P-UI-1's test.
        let source = try RepositoryRulesTests.text(of: "App/TagView.swift")
        #expect(source.contains(".foregroundStyle(Color.accentColor)"))
        #expect(source.contains(".strokeBorder(Color.accentColor,"))
        for fill in [".background(", ".fill(", ".opacity(", ".tint("] {
            #expect(!source.contains(fill), "\(fill)")
        }
    }

    @Test
    internal func `REQ-A11Y-1 the IPA is read before the Listen button beside it (D-336)`()
        throws
    {
        // VoiceOver goes by place, top to bottom, and the button stands on the respelling's
        // line: the two lines beside it are read whole only as a container of their own.
        let row = try RepositoryRulesTests.text(of: "App/PronunciationRow.swift")
        let lines = try #require(row.range(of: "                        ipaLine\n"))
        let button = try #require(
            row.range(of: "ListenButton(", range: lines.upperBound..<row.endIndex))
        #expect(
            row[lines.upperBound..<button.lowerBound]
                .contains(".accessibilityElement(children: .contain)"))
    }

    @Test
    internal func `REQ-UI-27 how a card's word is said is its only bold text (D-441)`() throws {
        for file in Self.cardFiles {
            let source = try RepositoryRulesTests.text(of: "App/\(file).swift")
            for mark in Self.boldMarks {
                #expect(!source.contains(mark), "\(mark) in \(file)")
            }
        }
        // The one bold font is the pronunciation's; the spelling is larger, and what a card
        // names smaller.
        let fonts = try RepositoryRulesTests.text(of: "App/Font+Card.swift")
        #expect(fonts.contains("cardSpellings: [Font] = [.largeTitle, .title, .title2]"))
        #expect(fonts.contains("cardRespelling = Font.title2.bold()"))
        #expect(fonts.contains("cardContext = Font.footnote"))
        #expect(fonts.components(separatedBy: ".bold()").count == 2)
        let uses = [
            "SpellingText": ".cardSpellings", "PronunciationRow": ".cardRespelling",
            "TagView": ".cardContext", "NamesLineView": ".cardContext",
        ]
        for (file, font) in uses {
            let source = try RepositoryRulesTests.text(of: "App/\(file).swift")
            #expect(source.contains(font), "\(font) in \(file)")
        }
    }
}
