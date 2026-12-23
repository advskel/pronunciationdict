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
        let lead = try TestEntries.said("lead", .word, ["lɛd", "lid"])
        let miner = try TestEntries.said("Lead", .person, ["lɛd"], "Ann Lead")
        let city = try TestEntries.said("Lead", .place, ["lid"], "Lead, South Dakota")
        let both = TestEntries.cards([lead, miner, city], typed: "lead")
        #expect(Self.sounds(both) == [["lɛd"], ["lid"]])
        #expect(
            both.map(\.lines) == [
                ["Word", "Person · Ann Lead"], ["Word", "Place · Lead, South Dakota"],
            ])
        // Without them the word is one card with both sounds.
        #expect(Self.sounds(TestEntries.cards([lead], typed: "lead")) == [["lɛd", "lid"]])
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
        // REQ-UI-11: each is the first sound of what it names, but only the card's own is common.
        #expect(joined.first?.pronunciations.map(\.label) == [.common, .also])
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
    internal func `REQ-UI-9 another spelling has a card of its own when it names more`() throws {
        let entries = try [
            TestEntries.said("al's", .brand, ["ælz"], "", detail: "Restaurant chain"),
            TestEntries.said("Als", .name, ["ælz"]), TestEntries.said("ALS", .word, ["ælz"]),
        ]
        // *Als* and *ALS* are alike apart from capitals; *al's* is another spelling.
        #expect(TestEntries.cards(entries, typed: "als").map(\.spelling) == ["Als", "al's"])
        // One said otherwise names something else, whatever its kind.
        let said = try [
            TestEntries.said("we'll", .word, ["wil"]), TestEntries.said("well", .word, ["wɛl"]),
        ]
        #expect(TestEntries.cards(said, typed: "well").map(\.spelling) == ["well", "we'll"])
    }

    @Test
    internal func `REQ-UI-9 the same letters said the same are not shown twice (O'Brien)`() throws {
        let brien = try [
            TestEntries.said("O'Brien", .name, ["oʊˈbɹaɪən"], "", detail: "surname"),
            TestEntries.said("Obrien", .name, ["oʊˈbɹaɪən"], "", detail: "surname and given name"),
        ]
        // The spelling typed is the one shown.
        #expect(TestEntries.cards(brien, typed: "obrien").map(\.spelling) == ["Obrien"])
        #expect(TestEntries.cards(brien, typed: "O'Brien").map(\.spelling) == ["O'Brien"])
        // A person of the other spelling is something more.
        let person = try TestEntries.said("O'Brien", .person, ["oʊˈbɹaɪən"], "Conan O'Brien")
        #expect(TestEntries.cards([person] + brien, typed: "obrien").count == 2)
    }

    @Test
    internal func `REQ-UI-9 the ʻokina makes no other spelling (Hawaii)`() throws {
        let hawaii = try [
            TestEntries.said("Hawaii", .place, ["həˈwaɪi"], "", detail: "U.S. state"),
            TestEntries.said("Hawaiʻi", .place, ["həˈwaɪi"], "Hawaiʻi (island)"),
        ]
        let cards = TestEntries.cards(hawaii, typed: "Hawaii")
        #expect(cards.map(\.lines) == [["Place · U.S. state; Hawaiʻi (island)"]])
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

    @Test
    internal func `REQ-UI-9 a place that says nothing goes where one is described (Valdez)`() throws
    {
        // The dictionaries' word is a surname and "a place", with one set of pronunciations; the
        // place is Alaska's, said otherwise.
        let valdez = try [
            TestEntries.said("Valdez", .place, ["vælˈdiz"], "Valdez, Alaska"),
            TestEntries.said("Valdez", .place, ["vælˈdɛz"]),
            TestEntries.said("Valdez", .name, ["vælˈdɛz"], "", detail: "surname"),
        ]
        let cards = TestEntries.cards(valdez, typed: "Valdez")
        #expect(cards.map(\.lines) == [["Place · Valdez, Alaska"], ["Name · surname"]])
        #expect(Self.sounds(cards) == [["vælˈdiz"], ["vælˈdɛz"]])
        // With no other word for its sound, it is another way to say the place described.
        let cerritos = try [
            TestEntries.said("Cerritos", .place, ["səˈɹitoʊz"], "Cerritos, California"),
            TestEntries.said("Cerritos", .place, ["sɛˈɹaɪtoʊs"]),
        ]
        let one = TestEntries.cards(cerritos, typed: "cerritos")
        #expect(one.map(\.lines) == [["Place · Cerritos, California"]])
        #expect(Self.sounds(one) == [["səˈɹitoʊz", "sɛˈɹaɪtoʊs"]])
        // Alone, it still shows.
        #expect(
            TestEntries.cards([cerritos[1]], typed: "cerritos").map(\.lines) == [["Place"]])
    }

    @Test
    internal func `REQ-UI-9 a name said nearly as an earlier card joins it (Raleigh)`() throws {
        let raleigh = try [
            TestEntries.said("Raleigh", .place, ["ˈɹɑli"], "Raleigh, North Carolina"),
            TestEntries.said("Raleigh", .name, ["ˈɹɔli"], "", detail: "surname"),
        ]
        let cards = TestEntries.cards(raleigh, typed: "Raleigh")
        #expect(
            cards.map(\.lines) == [["Place · Raleigh, North Carolina", "Name · surname"]])
        #expect(Self.sounds(cards) == [["ˈɹɑli", "ˈɹɔli"]])
        // REQ-USR-2: a favorite's copy makes the same card again.
        let copy = try #require(cards.first?.entries)
        #expect(TestEntries.cards(copy, typed: "Raleigh") == cards)
        // A place keeps its card: how it differs from the surname is what one looks up.
        let peabody = try [
            TestEntries.said("Peabody", .name, ["ˈpiˌbɑdi"], "", detail: "surname"),
            TestEntries.said("Peabody", .place, ["ˈpibədi"], "Peabody, Massachusetts"),
        ]
        #expect(TestEntries.cards(peabody, typed: "Peabody").count == 2)
    }

    @Test
    internal func `REQ-UI-9 a name said as the word also is joins it (croissant)`() throws {
        let croissant = try [
            TestEntries.said("croissant", .word, ["kɹəˈsɑnt", "kwɑˈsɑnt"]),
            TestEntries.said("Croissant", .name, ["kwɑˈsɑnt"], "", detail: "surname"),
        ]
        let cards = TestEntries.cards(croissant, typed: "croissant")
        #expect(cards.map(\.lines) == [["Word", "Name · surname"]])
        #expect(Self.sounds(cards) == [["kɹəˈsɑnt", "kwɑˈsɑnt"]])
        // A person said so has a card, and a bare person keeps the sound that is their own.
        let geronimo = try [
            TestEntries.said("Geronimo", .person, ["dʒəˈɹɑnɪmoʊ"]),
            TestEntries.said("Geronimo", .person, ["hɛˈɹɑnɪmoʊ"], "Sarah Geronimo"),
            TestEntries.said("geronimo", .word, ["dʒəˈɹɑnɪmoʊ"]),
        ]
        #expect(
            Self.sounds(TestEntries.cards(geronimo, typed: "geronimo")) == [
                ["dʒəˈɹɑnɪmoʊ"], ["hɛˈɹɑnɪmoʊ"],
            ])
    }

    @Test
    internal func `D-429 small letters show first what most people mean (maria)`() throws {
        let maria = try [
            TestEntries.said("Maria", .name, ["məˈɹiə"], "", detail: "given name"),
            TestEntries.said("maria", .word, ["ˈmɑɹiə"]),
        ]
        let first = { (entries: [Entry], text: String) in
            TestEntries.cards(entries, typed: text).first?.pronunciations.first?.ipa
        }
        #expect(first(maria, "maria") == "məˈɹiə")
        #expect(first(maria, "Maria") == "məˈɹiə")
        // Of one kind, the build puts the word in small letters first (REQ-IDX-3).
        let start = try [
            TestEntries.said("start", .word, ["stɑɹt"]),
            TestEntries.said("START", .word, ["stɑt"]),
        ]
        #expect(first(start, "start") == "stɑɹt")
        #expect(first(start, "START") == "stɑt")
    }
}
