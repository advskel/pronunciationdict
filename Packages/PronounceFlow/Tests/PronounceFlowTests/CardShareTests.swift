import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of which cards a result has, what each holds, and in what order (REQ-UI-9, REQ-FLOW-4,
/// D-396).
internal struct CardShareTests {
    /// The IPA of each card's pronunciations.
    ///
    /// - Parameter cards: The cards.
    /// - Returns: The IPA, card by card.
    private static func sounds(_ cards: [EntryCard]) -> [[String]] {
        cards.map { $0.pronunciations.map(\.ipa) }
    }

    @Test
    internal func `REQ-UI-9 people of one surname share a card for each sound (Koch)`() throws {
        let entries = try [
            TestEntries.said("koch", .word, ["kɑtʃ", "kɔtʃ"]),
            TestEntries.said("Koch", .name, ["koʊk", "kɑk", "kɔk", "kɑtʃ"], "", detail: "surname"),
            TestEntries.said("Koch", .person, ["koʊk"], "Bill Koch"),
            TestEntries.said("Koch", .person, ["koʊk"], "Charles Koch"),
            TestEntries.said("Koch", .person, ["kɑtʃ"], "Ed Koch"),
            TestEntries.said("Koch", .person, ["kɑk"], "Robert Koch"),
        ]
        let cards = TestEntries.cards(entries, typed: "Koch")
        // The name, spelled as typed, comes first; the word comes after every one spelled so,
        // but its sound's card is placed by Ed Koch's.
        #expect(Self.sounds(cards) == [["koʊk", "kɔk"], ["kɑtʃ", "kɔtʃ"], ["kɑk"]])
        #expect(cards.map(\.position) == [0, 1, 2])
        #expect(
            cards.map(\.lines) == [
                ["Name · surname", "Person · Bill Koch; Charles Koch"],
                ["Word", "Name · surname", "Person · Ed Koch"],
                ["Name · surname", "Person · Robert Koch"],
            ])
        // Every entry's pronunciations are all on some card.
        #expect(
            TestEntries.cards(entries, typed: "koch").map(\.spelling) == ["koch", "Koch", "Koch"])
    }

    @Test
    internal func `REQ-UI-9 a surname said both ways is on both cards, the places apart (Lima)`()
        throws
    {
        let entries = try [
            TestEntries.said("Lima", .name, ["ˈlimə", "ˈlaɪmə"], "", detail: "surname"),
            TestEntries.said("Lima", .place, ["ˈlimə"], "Lima", detail: "Capital of Peru"),
            TestEntries.said("Lima", .place, ["ˈlaɪmə"], "Lima, Ohio"),
        ]
        let cards = TestEntries.cards(entries, typed: "Lima")
        #expect(Self.sounds(cards) == [["ˈlimə"], ["ˈlaɪmə"]])
        #expect(
            cards.map(\.lines) == [
                ["Name · surname", "Place · Capital of Peru"],
                ["Name · surname", "Place · Lima, Ohio"],
            ])
        // REQ-USR-2: the surname is on each card with only the sound the card shows.
        #expect(
            cards.map { $0.entries.map { $0.pronunciations.map(\.ipa) } } == [
                [["ˈlimə"], ["ˈlimə"]], [["ˈlaɪmə"], ["ˈlaɪmə"]],
            ])
    }

    @Test
    internal func `REQ-UI-9 a word's second sound has a card only when it is some entry's first`()
        throws
    {
        let bass = try TestEntries.said("bass", .word, ["bæs", "beɪs"])
        let singer = try TestEntries.said("Bass", .person, ["bæs"], "Lance Bass")
        let sound = try TestEntries.said("Bass", .title, ["beɪs"], "Bass (sound)")
        let both = TestEntries.cards([bass, singer, sound], typed: "bass")
        #expect(Self.sounds(both) == [["bæs"], ["beɪs"]])
        #expect(
            both.map(\.lines) == [
                ["Word", "Person · Lance Bass"], ["Word", "Title · Bass (sound)"],
            ])
        // Without it the word is one card with both sounds, the way *lead* is.
        let lead = try TestEntries.said("lead", .word, ["lid", "lɛd"])
        #expect(Self.sounds(TestEntries.cards([lead], typed: "lead")) == [["lid", "lɛd"]])
    }

    @Test
    internal func `REQ-UI-9 a card that names nothing new joins the earlier one (Washington)`()
        throws
    {
        let entries = try [
            TestEntries.said(
                "Washington", .place, ["ˈwɔʃɪŋtən", "ˈwɑʃɪŋtən"], "", detail: "U.S. state"),
            TestEntries.said("Washington", .person, ["ˈwɔʃɪŋtən", "ˈwɑʃɪŋtən"]),
            TestEntries.said(
                "Washington", .name, ["ˈwɑʃɪŋtən", "ˈwɔʃɪŋtən"], "", detail: "surname"),
        ]
        let cards = TestEntries.cards(entries, typed: "Washington")
        #expect(Self.sounds(cards) == [["ˈwɔʃɪŋtən", "ˈwɑʃɪŋtən"]])
        #expect(cards.first?.pronunciations.map(\.label) == [.common, .also])
        // REQ-UI-10: "Person" alone says nothing that the name's line does not.
        #expect(cards.first?.lines == ["Place · U.S. state", "Name · surname"])
        // REQ-USR-2: the copy a favorite keeps makes the same card, whatever it is called.
        let builder = CardBuilder(sources: TestEntries.sources)
        #expect(builder.card(ofCopy: try #require(cards.first).entries) == cards.first)
    }

    @Test
    internal func `REQ-UI-9 a card stays when a later one names more (lead)`() throws {
        let word = try TestEntries.said("lead", .word, ["lɛd", "lid"])
        let city = try TestEntries.said("Lead", .place, ["lid"], "Lead, South Dakota")
        // The metal's card comes first, and Lead's says something it does not.
        let both = TestEntries.cards([word, city], typed: "lead")
        #expect(Self.sounds(both) == [["lɛd"], ["lid"]])
        #expect(both.map(\.lines) == [["Word"], ["Word", "Place · Lead, South Dakota"]])
        // With the city typed, its card comes first and names all that the metal's does.
        let joined = TestEntries.cards([word, city], typed: "Lead")
        #expect(Self.sounds(joined) == [["lid", "lɛd"]])
        // REQ-UI-11: each is the first sound of what it names, so both are common.
        #expect(joined.first?.pronunciations.map(\.label) == [.common, .common])
    }

    @Test
    internal func `REQ-UI-9 ɝ and ɚ are one sound on a card, and a moved stress is not`() throws {
        let berlin = try [
            TestEntries.said("Berlin", .name, ["bɝˈlɪn"]),
            TestEntries.said("Berlin", .place, ["bɚˈlɪn"], "Berlin", detail: "Capital of Germany"),
            TestEntries.said("Berlin", .place, ["ˈbɝlən"], "Berlin, New Hampshire"),
        ]
        let cards = TestEntries.cards(berlin, typed: "Berlin")
        #expect(cards.count == 2)
        #expect(cards.first?.lines == ["Name", "Place · Capital of Germany"])
        #expect(cards.first?.pronunciations.count == 1)
    }

    @Test
    internal func `REQ-UI-9 spellings of different merge keys never share a card`() throws {
        let entries = try [
            TestEntries.said("al's", .word, ["ælz"]), TestEntries.said("Als", .name, ["ælz"]),
            TestEntries.said("ALS", .word, ["ælz"]),
        ]
        // *Als* and *ALS* are alike apart from capitals; *al's* is another spelling.
        #expect(
            TestEntries.cards(entries, typed: "als").map(\.spelling) == ["al's", "Als"].reversed())
    }

    @Test
    internal func `REQ-FLOW-4 the entries spelled as typed place the cards (polish, Polish)`()
        throws
    {
        let entries = try [
            TestEntries.said("polish", .word, ["ˈpɑlɪʃ"]),
            TestEntries.said("Polish", .language, ["ˈpoʊlɪʃ"], "", detail: "Language of Poland"),
        ]
        #expect(
            TestEntries.cards(entries, typed: "polish").map(\.spelling) == ["polish", "Polish"])
        #expect(
            TestEntries.cards(entries, typed: "Polish").map(\.spelling) == ["Polish", "polish"])
        #expect(
            TestEntries.cards(entries, typed: " POLISH ").map(\.spelling) == ["polish", "Polish"])
    }

    @Test
    internal func `REQ-UI-10 a card's spelling is its first entry's, however it was typed (Texas)`()
        throws
    {
        // REQ-IDX-3 puts the main kind first.
        let entries = try [
            TestEntries.said("Texas", .place, ["ˈtɛksəs"], "Texas", detail: "U.S. state"),
            TestEntries.said("texas", .word, ["ˈtɛksəs"]),
        ]
        let cards = TestEntries.cards(entries, typed: "texas")
        #expect(cards.map(\.spelling) == ["Texas"])
        #expect(cards.first?.lines == ["Place · U.S. state", "Word"])
    }

    @Test
    internal func `REQ-UI-9 an entry without an American pronunciation has a card of its own`()
        throws
    {
        let original = try TestEntries.entry(
            "rose", .word, [TestEntries.original("ʁoz", "fr", note: nil)])
        let cards = TestEntries.cards([original, try TestEntries.said("Rose", .name, ["ɹoʊz"])])
        #expect(Self.sounds(cards) == [["ʁoz"], ["ɹoʊz"]])
    }
}
