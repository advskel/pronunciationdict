import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a card with several main sounds (REQ-UI-34, D-541).
internal struct MainSoundsTests {
    /// The card of a word.
    ///
    /// - Parameters:
    ///   - main: The sounds that the dictionary calls common.
    ///   - others: Its other sounds.
    ///   - name: The sound of a name spelled so, if there is one.
    /// - Returns: The first card.
    /// - Throws: An error when an entry breaks a rule.
    private static func card(_ main: [String], _ others: [String], name: String? = nil) throws
        -> EntryCard
    {
        let common = try main.map { ipa in
            try TestEntries.american(ipa, ["cmudict"], label: .common, note: nil)
        }
        let also = try others.map { ipa in
            try TestEntries.american(ipa, ["cmudict"], label: .also, note: nil)
        }
        let word = try TestEntries.entry("pecan", .word, common + also)
        let names = try name.map { try [TestEntries.said("Pecan", .name, [$0])] } ?? []
        return try #require(TestEntries.cards([word] + names, typed: "pecan").first)
    }

    @Test
    internal func `REQ-UI-34 every common sound is a main one, and a line counts them`() throws {
        let two = try Self.card(["ˈvizə", "ˈvisə"], ["ˈvaɪzə"])
        #expect(two.mainSounds.map(\.ipa) == ["ˈvizə", "ˈvisə"])
        #expect(two.otherSounds.map(\.ipa) == ["ˈvaɪzə"])
        #expect(two.saysMore)
        #expect(DisplayTexts.mainSoundsLine(of: two) == "Both are common in the US")
        let three = try Self.card(["piˈkɑn", "pəˈkɑn", "ˈpikæn"], [])
        #expect(three.mainSounds.count == 3)
        #expect(!three.saysMore)
        #expect(DisplayTexts.mainSoundsLine(of: three) == "All 3 are common in the US")
        #expect(
            DisplayTexts.copiedLine(of: two) == "pecan: /ˈvizə/, VEE-zuh; /ˈvisə/, VEE-suh")
    }

    @Test
    internal func `REQ-UI-34 a card with one common sound has one main sound and no line`() throws {
        let card = try Self.card(["ˈvizə"], ["ˈvisə"])
        #expect(card.mainSounds.map(\.ipa) == ["ˈvizə"])
        #expect(card.otherSounds.map(\.ipa) == ["ˈvisə"])
        #expect(DisplayTexts.mainSoundsLine(of: card) == nil)
    }

    @Test
    internal func `REQ-UI-34 a name on the card changes nothing of the main sounds`() throws {
        let card = try Self.card(["ˈvizə", "ˈvisə"], [], name: "ˈvizə")
        #expect(card.mainSounds.map(\.ipa) == ["ˈvizə", "ˈvisə"])
        #expect(card.mainSounds.map(\.whose) == [[], []])
        // A favorite's copy makes the same card again (REQ-USR-2).
        let copy = CardBuilder(sources: TestEntries.sources).card(ofCopy: card.entries)
        #expect(copy?.mainSounds == card.mainSounds)
    }
}
