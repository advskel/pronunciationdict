import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a card's pronunciations: how the same sound from several entries becomes one, with
/// its text, label, note, sources, and marks (REQ-UI-11 to REQ-UI-13, D-396).
internal struct SoundFormsTests {
    /// The one card of entries that share a sound.
    ///
    /// - Parameter pronunciations: Each entry's pronunciations; the entries are places named by
    ///   their number.
    /// - Returns: The card.
    /// - Throws: An issue when the entries do not make one card.
    private static func card(_ pronunciations: [[Pronunciation]]) throws -> EntryCard {
        let entries = try pronunciations.enumerated().map { index, own in
            try TestEntries.entry("Rose", .place, own, context: "Rose \(index)", detail: nil)
        }
        let cards = TestEntries.cards(entries)
        #expect(cards.count == 1)
        return try #require(cards.first)
    }

    /// A pronunciation with the articles Wikipedia gives it in.
    ///
    /// - Parameters:
    ///   - ipa: The IPA.
    ///   - articles: The articles' titles.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it breaks a rule.
    private static func wikipedia(_ ipa: String, _ articles: [String]) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: .common,
            sources: [.wikipedia],
            confidence: 1,
            references: articles.map { SourceReference(source: .wikipedia, text: $0) }
        )
    }

    @Test
    internal func `REQ-UI-11 the text is the one most sources give, each counted once`() throws {
        // Wikipedia gives ə twice, which counts once; three sources give ɪ.
        let card = try Self.card([
            [TestEntries.american("ˈɹoʊzəz", ["wikipedia"])],
            [TestEntries.american("ˈɹoʊzəz", ["wikipedia"])],
            [TestEntries.american("ˈɹoʊzɪz", ["cmudict", "misaki_gold", "amepd"])],
        ])
        #expect(card.pronunciations.map(\.ipa) == ["ˈɹoʊzɪz"])
        // REQ-UI-12: every source, in rank order.
        #expect(
            card.pronunciations.map(\.sourceNames)
                == [["Wikipedia", "Misaki (gold)", "AmEPD", "CMUdict"]])
        #expect(card.pronunciations.first?.respelling == "ROH-ziz")
    }

    @Test
    internal func `REQ-UI-11 of texts as many sources give, the highest-ranked source's shows`()
        throws
    {
        let ranked = try Self.card([
            [TestEntries.american("ˈɹoʊzɪz", ["cmudict"])],
            [TestEntries.american("ˈɹoʊzəz", ["misaki_gold"])],
        ])
        #expect(ranked.pronunciations.map(\.ipa) == ["ˈɹoʊzəz"])
        // The same source gives both: the first in code-point order.
        let tied = try Self.card([
            [TestEntries.american("ˈɹoʊzɪz", ["cmudict"])],
            [TestEntries.american("ˈɹoʊzəz", ["cmudict"])],
        ])
        #expect(tied.pronunciations.map(\.ipa) == ["ˈɹoʊzəz"])
    }

    @Test
    internal func `REQ-UI-11 each note shows once, joined by semicolons`() throws {
        let card = try Self.card([
            [TestEntries.american("ɹoʊz", ["amepd"], label: .common, note: "noun")],
            [TestEntries.american("ɹoʊz", ["amepd"], label: .common, note: "verb: past")],
            [TestEntries.american("ɹoʊz", ["amepd"], label: .common, note: "noun")],
        ])
        #expect(card.pronunciations.map(\.note) == ["noun; verb: past"])
    }

    @Test
    internal func `REQ-UI-13 the link is the article of the first meaning that has one`() throws {
        let card = try Self.card([
            [TestEntries.american("ɹoʊz", ["cmudict"])],
            [Self.wikipedia("ɹoʊz", ["Rose Zeta", "Rose Eta"])],
            [Self.wikipedia("ɹoʊz", ["Rose Alpha", "Rose Zeta"])],
        ])
        #expect(
            card.pronunciations.first?.wikipediaArticles.map(\.title)
                == ["Rose Eta", "Rose Zeta", "Rose Alpha"])
    }

    @Test
    internal func `REQ-UI-11 an AI answer beside a sourced sound is no AI answer`() throws {
        let generated = try TestEntries.american(
            "ɹoʊz", ["generated"], label: .aiAnswer, note: nil)
        let sourced = try TestEntries.american("ɹoʊz", ["cmudict"])
        let both = try #require(try Self.card([[generated], [sourced]]).pronunciations.first)
        #expect(both.label == .common)
        #expect(both.flags.isEmpty)
        #expect(both.sourceNames == ["CMUdict", "AI answers"])
        // Alone, however many entries give it, it stays one.
        let alone = try #require(try Self.card([[generated], [generated]]).pronunciations.first)
        #expect(alone.label == .aiAnswer)
        #expect(alone.flags == [.mayBeWrong])
    }

    @Test
    internal func `REQ-UI-11 a label the entries do not agree on is common, also, or american`()
        throws
    {
        let common = try TestEntries.american("ɹoʊz", ["cmudict"])
        let american = try TestEntries.american(
            "ɹoʊz", ["cmudict"], label: .american, note: nil)
        let also = try TestEntries.american("ɹoʊs", ["cmudict"], label: .also, note: nil)
        let local = try TestEntries.american("ɹoʊs", ["wikipedia"], label: .local, note: nil)
        let card = try Self.card([[american, also], [common, local]])
        #expect(card.pronunciations.map(\.label) == [.common, .also])
        // The entries agree: the label stays, whatever the card's other entries say.
        #expect(try Self.card([[american], [american]]).pronunciations.map(\.label) == [.american])
        #expect(
            try Self.card([[common], [common, local]]).pronunciations.map(\.label)
                == [.common, .local])
        let french = try TestEntries.original("ʁoz", "fr", note: nil)
        let loan = try Self.card([[american, french], [common, also], [american, french]])
        #expect(loan.pronunciations.map(\.label) == [.american, .also, .original])
        #expect(loan.pronunciations.map(\.ipa) == ["ɹoʊz", "ɹoʊs", "ʁoz"])
    }

    @Test
    internal func `REQ-UI-11 originals of two languages stay two, after the American ones`() throws
    {
        let american = try TestEntries.american("ɹoʊz", ["amepd"])
        let also = try TestEntries.american("ɹoʊs", ["amepd"], label: .also, note: nil)
        let card = try Self.card([
            [american, TestEntries.original("ʁoz", "fr", note: nil)],
            [american, also, TestEntries.original("ʁoz", "de", note: nil)],
        ])
        #expect(card.pronunciations.map(\.languageName) == [nil, nil, "French", "German"])
    }

    @Test
    internal func `REQ-UI-11 a label the card loses stands after its own meaning`() throws {
        let worcester = "ˈwʊstɚ"
        let entries = try [
            TestEntries.entry(
                "Worcester",
                .place,
                [TestEntries.american(worcester, ["wikipedia"])],
                context: "Worcester, England",
                detail: nil
            ),
            TestEntries.entry(
                "Worcester",
                .place,
                [
                    TestEntries.american(worcester, ["override"], label: .local, note: nil),
                    TestEntries.american("ˈwɪstə", ["override"], label: .local, note: nil),
                ],
                context: "Worcester, Massachusetts",
                detail: nil
            ),
            TestEntries.entry(
                "Worcester",
                .person,
                [TestEntries.american(worcester, ["wikipedia"], label: .own, note: nil)],
                context: "Ann Worcester",
                detail: nil
            ),
        ]
        let card = try #require(TestEntries.cards(entries).first)
        #expect(
            card.lines == [
                "Place · Worcester, England; Worcester, Massachusetts (local)",
                "Person · Ann Worcester (own pronunciation)",
            ])
        #expect(card.pronunciations.map(\.label) == [.common, .local])
        // REQ-UI-12: the override list is among the sources.
        #expect(card.pronunciations.map(\.flags) == [[.checked], [.checked]])
        // Alone, the place's pronunciation says it itself.
        let alone = try #require(TestEntries.cards([entries[1]]).first)
        #expect(alone.pronunciations.map(\.label) == [.local, .local])
        #expect(alone.lines == ["Place · Worcester, Massachusetts"])
    }
}
