import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of clear cards: whose each sound is, tags with parts of speech, and what is not shown
/// (REQ-UI-10, REQ-UI-11, REQ-UI-14, D-430, D-431).
internal struct ClearCardsTests {
    /// A word's entry for one use.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - sense: The parts of speech.
    ///   - ipas: The pronunciations.
    ///   - hint: The hint, if any.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    private static func word(
        _ spelling: String, _ sense: [PronunciationTag], _ ipas: [String], hint: String?
    ) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: ipas.map { try TestEntries.american($0, ["wikipedia"]) },
            detail: hint,
            sense: sense
        )
    }

    /// The tag of each line of each card.
    ///
    /// - Parameter cards: The cards.
    /// - Returns: The tags, by card.
    private static func tags(_ cards: [EntryCard]) -> [[String]] {
        cards.map { $0.names.map(DisplayTexts.tag) }
    }

    @Test
    internal func `REQ-UI-10 each use said its own way has a card with its part of speech`()
        throws
    {
        let affect = TestEntries.cards([
            try Self.word("affect", [.verb], ["əˈfɛkt"], hint: nil),
            try Self.word("affect", [.noun], ["ˈæfɛkt"], hint: nil),
        ])
        #expect(Self.tags(affect) == [["Word · verb"], ["Word · noun"]])
        #expect(DisplayTexts.copiedLine(of: affect[0]) == "affect (verb): /əˈfɛkt/, uh-FEKT")
        // D-437: the hint stands beside the tag.
        let bass = TestEntries.cards([
            try Self.word("bass", [.noun], ["bæs"], hint: "fish"),
            try Self.word("bass", [.noun], ["beɪs"], hint: "sound"),
            try TestEntries.said("Bass", .name, ["bæs"], "", detail: "surname"),
        ])
        #expect(
            bass.map(\.lines) == [
                ["Word · noun · fish", "Name · surname"], ["Word · noun · sound"],
            ])
        #expect(bass[0].names.map(DisplayTexts.mainTitle) == ["fish", "surname"])
        let read = TestEntries.cards([
            try Self.word("read", [.verb], ["ɹid"], hint: nil),
            try Self.word("read", [.verb, .past], ["ɹɛd"], hint: nil),
        ])
        #expect(Self.tags(read) == [["Word · verb"], ["Word · verb, past tense"]])
        #expect(DisplayTexts.spokenLine(of: read[1].names[0]) == "Word · verb, past tense")
    }

    @Test
    internal func `REQ-UI-10 a word's article stands in its line, and two uses have two`() throws {
        let bow = try #require(
            TestEntries.cards([
                try Self.word("bow", [.noun], ["boʊ"], hint: nil),
                try TestEntries.said("bow", .word, ["boʊ"], "Bow tie", detail: "Necktie"),
            ]).first)
        #expect(bow.lines == ["Word · noun · Bow tie"])
        // *address* the noun is said both ways, the verb one: one card, whose other sound says
        // that it is the noun's (D-412).
        let address = TestEntries.cards([
            try Self.word("address", [.verb], ["əˈdɹɛs"], hint: nil),
            try Self.word("address", [.noun], ["ˈædɹɛs", "əˈdɹɛs"], hint: nil),
        ])
        #expect(Self.tags(address) == [["Word · verb", "Word · noun"]])
        #expect(address[0].otherSounds.map(\.whose) == [["noun"]])
    }

    @Test
    internal func `REQ-UI-11 a sound of a later meaning says whose it is`() throws {
        let name = try TestEntries.said("Nancy", .name, ["ˈnænsi"], "", detail: "given name")
        let city = try TestEntries.said(
            "Nancy", .place, ["ˈnænsi", "nɑnˈsi"], "Nancy, France", detail: "City")
        let card = try #require(TestEntries.cards([name, city]).first)
        #expect(card.ownPronunciation?.whose.isEmpty == true)
        #expect(card.otherSounds.first.flatMap(DisplayTexts.aside) == "Nancy, France")
        // Said of the first meaning too, it is everyone's.
        let both = try TestEntries.said("Nancy", .name, ["ˈnænsi", "nɑnˈsi"], "", detail: "name")
        let shared = try #require(TestEntries.cards([both, city]).first)
        #expect(shared.otherSounds.map(\.whose) == [[]])
    }

    @Test
    internal func `P-UI-2 four other sounds show, and the original-language ones always`() throws {
        let sounds = ["kɹəˈsɑnt", "ˈkɹwæsɑn", "ˈkwæsɑn", "kwɑˈsɑn", "kɹwɑˈsɑn", "ˈkɹɔsənt"]
        let pronunciations = try sounds.map { try TestEntries.american($0, ["wikipedia"]) }
        let card = try #require(
            TestEntries.cards([
                try TestEntries.entry(
                    "croissant",
                    .word,
                    pronunciations + [try TestEntries.original("kʁwa.sɑ̃", "fr", note: nil)])
            ]).first)
        #expect(card.ownPronunciation?.ipa == sounds[0])
        #expect(card.otherSounds.count == 5)
        #expect(EntryCard.otherSoundsShown == 4)
        #expect(card.originals.map(\.ipa) == ["kʁwa.sɑ̃"])
        #expect(card.originals.first.flatMap(DisplayTexts.aside) == "French (original)")
    }

    @Test
    internal func `REQ-UI-10 under the title stand the detail without years, then the others`()
        throws
    {
        let people = try [
            ("Patrick Swayze", "American actor (1952–2009)"), ("Don Swayze", "Actor"),
            ("Patsy Swayze", "Dancer"), ("John Swayze", "Newsman"),
        ].map { try TestEntries.said("Swayze", .person, ["ˈsweɪzi"], $0.0, detail: $0.1) }
        let line = try #require(TestEntries.cards(people).first?.names.first)
        #expect(DisplayTexts.mainTitle(of: line) == "Patrick Swayze")
        #expect(
            DisplayTexts.underTitle(of: line) == "American actor; also Don Swayze; Patsy Swayze")
        #expect(line.hiddenCount == 1)
        #expect(
            DisplayTexts.spokenLine(of: line)
                == "Person, Patrick Swayze, American actor; also Don Swayze; Patsy Swayze")
        #expect(DisplayTexts.withoutYears("Film (sequel)") == "Film (sequel)")
        #expect(DisplayTexts.withoutYears("(1984)") == "(1984)")
        let bare = KindMeanings(kind: .word, meanings: [CardMeaning(kind: .word)])
        #expect(DisplayTexts.underTitle(of: bare) == nil)
    }

    @Test
    internal func `D-431 a guess has no tag, and a favorite of one names nothing`() throws {
        let guess = try TestEntries.american("blɔɹp", ["small-model"], label: .guess, note: nil)
        let card = try #require(
            TestEntries.cards([try TestEntries.entry("blorp", .word, [guess])]).first)
        #expect(card.names.isEmpty)
        let key = try #require(FavoriteKey(card: card))
        #expect(DisplayTexts.names(of: FavoriteItem(key: key, card: card)) == nil)
        // A guess that says what it is keeps its line.
        let place = try #require(
            TestEntries.cards([
                try TestEntries.entry("Blorp", .place, [guess], context: "Blorp, Ohio", detail: nil)
            ]).first)
        #expect(place.lines == ["Place · Blorp, Ohio"])
    }

    @MainActor
    @Test
    internal func `REQ-USR-5 Show sources is off at first, and is kept`() {
        let store = StandInSettings()
        let settings = DisplaySettings(store: store)
        #expect(!settings.showsSources)
        settings.showsSources = true
        #expect(DisplaySettings(store: store).showsSources)
    }
}
