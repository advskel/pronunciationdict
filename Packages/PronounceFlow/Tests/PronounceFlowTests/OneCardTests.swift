import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of what makes two cards one: sounds that read the same, a person of whom nothing is said,
/// and a second spelling; and of the sound such a card shows large (REQ-UI-9, REQ-UI-11, D-463,
/// D-464, D-465).
internal struct OneCardTests {
    /// The letters of each card's American English sounds.
    ///
    /// - Parameter cards: The cards.
    /// - Returns: The respellings, card by card.
    private static func respellings(_ cards: [EntryCard]) -> [[String]] {
        cards.map { $0.pronunciations.compactMap { $0.respelling?.text } }
    }

    /// A word's entry for one use, or for none.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - sense: The parts of speech; none for a word not split by them.
    ///   - ipas: The pronunciations.
    ///   - detail: The detail, if any.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    private static func word(
        _ spelling: String, _ sense: [PronunciationTag], _ ipas: [String], detail: String?
    ) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: ipas.map { try TestEntries.american($0, ["wikipedia"]) },
            detail: detail,
            sense: sense
        )
    }

    /// The word *even*, which is also said as the name Even is.
    ///
    /// - Returns: The entries, in `sort` order.
    /// - Throws: `EntryError` if one breaks a rule.
    private static func even() throws -> [Entry] {
        try [
            TestEntries.said("even", .word, ["ˈivən", "əˈvɛn"]),
            TestEntries.said("Even", .name, ["əˈvɛn"], "", detail: "surname"),
        ]
    }

    @Test
    internal func `D-464 two sounds that read the same are one on a card (the)`() throws {
        let the = try TestEntries.entry(
            "the",
            .word,
            [
                TestEntries.american("ðə", ["cmudict"], label: .common, note: "before a consonant"),
                TestEntries.american("ði", ["cmudict"], label: .also, note: nil),
                TestEntries.american(
                    "ðʌ", ["wikipedia", "misaki_gold"], label: .also, note: "stressed"),
            ]
        )
        let card = try #require(TestEntries.cards([the], typed: "the").first)
        #expect(Self.respellings([card]) == [["THUH", "THEE"]])
        // REQ-UI-11: the IPA is the first sound's, however many sources give the other, and the
        // notes and the sources of both stay.
        let own = try #require(card.ownPronunciation)
        #expect(own.ipa == "ðə")
        #expect(own.note == "before a consonant; stressed")
        #expect(own.sourceNames == ["Wikipedia", "Misaki (gold)", "CMUdict"])
    }

    @Test
    internal func `D-464 two entries that read the same share a card (Moran)`() throws {
        let moran = try [
            TestEntries.said("Moran", .name, ["məˈɹæn"], "", detail: "surname"),
            TestEntries.said("Moran", .person, ["ˈmɔɹən"], "Dylan Moran"),
            TestEntries.said("Moran", .person, ["mʌˈɹæn"], "Jerry Moran"),
        ]
        let cards = TestEntries.cards(moran, typed: "Moran")
        #expect(Self.respellings(cards) == [["muh-RAN"], ["MOR-uhn"]])
        #expect(
            cards.map(\.lines) == [
                ["Name · surname", "Person · Jerry Moran"], ["Person · Dylan Moran"],
            ])
        // Another spelling said so names nothing new.
        let spelled = try [
            TestEntries.said("Mo'ran", .name, ["məˈɹæn"]),
            TestEntries.said("Moran", .name, ["mʌˈɹæn"]),
        ]
        #expect(TestEntries.cards(spelled, typed: "moran").map(\.spelling) == ["Moran"])
        // One that only counts as the same with ɝ read as ɚ is respelled otherwise, and stays.
        let percent = try [
            TestEntries.said("percent", .word, ["pɚˈsɛnt"]),
            TestEntries.said("per cent", .word, ["ˈpɝ ˈsɛnt"]),
        ]
        #expect(
            Self.respellings(TestEntries.cards(percent, typed: "percent"))
                == [["per-SENT"], ["PUR SENT"]])
    }

    @Test
    internal func `D-463 a card that took in another shows first what it names first (Even)`()
        throws
    {
        for text in ["even", "Even", "EVEN"] {
            let cards = TestEntries.cards(try Self.even(), typed: text)
            #expect(Self.respellings(cards) == [["EE-vuhn", "uh-VEN"]])
            #expect(cards.first?.lines == ["Word", "Name · surname"])
            // REQ-UI-11: the word, its first meaning, is said both ways.
            #expect(cards.first?.pronunciations.map(\.whose) == [[], []])
        }
        // The same when the word has a third sound, which is on a card of its own.
        let entries = try [
            TestEntries.said("even", .word, ["ˈivən", "əˈvɛn", "ˈeɪvən"]),
            TestEntries.said("Even", .name, ["əˈvɛn"], "", detail: "surname"),
            TestEntries.said("Even", .place, ["ˈeɪvən"], "Even, Iowa"),
        ]
        #expect(
            Self.respellings(TestEntries.cards(entries, typed: "Even"))
                == [["EE-vuhn", "uh-VEN"], ["AY-vuhn"]])
    }

    @Test
    internal func `D-463 a card that took in nothing keeps its sound and its place`() throws {
        // The word is on both cards, first on each, and the second card stands for its other sound.
        let colon = try [
            TestEntries.said("colon", .word, ["ˈkoʊlən", "koʊˈloʊn"]),
            TestEntries.said("Colon", .place, ["koʊˈloʊn"], "Colón, Panama"),
            TestEntries.said("Colon", .place, ["ˈkoʊlən"], "Colon, Michigan"),
        ]
        let small = TestEntries.cards(colon, typed: "colon")
        #expect(Self.respellings(small) == [["KOH-luhn"], ["koh-LOHN"]])
        #expect(small.map { $0.names.first?.kind } == [.word, .word])
        #expect(
            Self.respellings(TestEntries.cards(colon, typed: "Colon"))
                == [["koh-LOHN"], ["KOH-luhn"]])
    }

    @Test
    internal func `REQ-USR-2 the star is on however the word was typed (Even)`() throws {
        let builder = CardBuilder(sources: TestEntries.sources)
        let cards = try ["even", "Even"].map { text in
            try #require(TestEntries.cards(try Self.even(), typed: text).first)
        }
        for card in cards {
            let copy = try #require(builder.card(ofCopy: card.entries))
            let favorite = FavoriteItem(key: try #require(FavoriteKey(card: card)), card: copy)
            #expect(cards.allSatisfy(favorite.stars))
        }
    }

    @Test
    internal func `REQ-USR-2 a copy keeps every entry on its one card (Baez)`() throws {
        // A result would make two cards of these: the surname's first sound is a card's own.
        let entries = try [
            TestEntries.said("Baez", .name, ["baɪz"], "", detail: "surname"),
            TestEntries.said("Baez", .person, ["ˈbaɪɛz"], "Joan Baez"),
        ]
        #expect(TestEntries.cards(entries, typed: "Baez").count == 2)
        let builder = CardBuilder(sources: TestEntries.sources)
        let card = try #require(builder.card(ofCopy: entries))
        #expect(Self.respellings([card]) == [["BĪZ", "BĪ-ez"]])
        #expect(card.lines == ["Name · surname", "Person · Joan Baez"])
        #expect(card.entries == entries)
        // One copied whole, before any entry had a sense, is one card too, and no entry is none.
        let lead = try #require(
            builder.card(ofCopy: [try TestEntries.said("lead", .word, ["lɛd", "lid"])]))
        #expect(Self.respellings([lead]) == [["LED", "LEED"]])
        #expect(builder.card(ofCopy: []) == nil)
    }

    @Test
    internal func `D-465 a person of whom nothing is said has no card beside one named (Warhol)`()
        throws
    {
        let warhol = try [
            TestEntries.said("Warhol", .person, ["ˈwɔɹhoʊl"], "Andy Warhol"),
            TestEntries.said("Warhol", .person, ["ˈwɔɹhɑl"]),
        ]
        let cards = TestEntries.cards(warhol, typed: "warhol")
        #expect(Self.respellings(cards) == [["WOR-hohl", "WOR-hahl"]])
        #expect(cards.map(\.lines) == [["Person · Andy Warhol"]])
        // REQ-UI-11: a card that names one thing need not say whose the other sound is.
        #expect(cards.first?.otherSounds.map(\.whose) == [[]])
        // With another entry that is said so, the bare one adds nothing.
        let name = try TestEntries.said("Warhol", .name, ["ˈwɔɹhɑl"], "", detail: "surname")
        let named = TestEntries.cards([warhol[0], warhol[1], name], typed: "warhol")
        #expect(named.map { $0.entries.map(\.kind) } == [[.person], [.name]])
        // A second person who is named keeps a card, and a bare one alone has one.
        let other = try TestEntries.said("Warhol", .person, ["ˈwɔɹhɑl"], "Ann Warhol")
        #expect(TestEntries.cards([warhol[0], other], typed: "warhol").count == 2)
        #expect(TestEntries.cards([warhol[1]], typed: "warhol").map(\.lines) == [["Person"]])
    }

    @Test
    internal func `REQ-UI-9 a bare entry stays when the others lack a source of its sound`() throws
    {
        let place = try TestEntries.said("Rose", .place, ["ɹoʊs"], "Rose, Ohio")
        let name = try TestEntries.said("Rose", .name, ["ɹoʊz"], "", detail: "surname")
        for (source, sources) in [
            ("wikipedia", ["Wikipedia"]), ("cmudict", ["Wikipedia", "CMUdict"]),
        ] {
            let bare = try TestEntries.entry(
                "Rose", .place, [TestEntries.american("ɹoʊz", [source])])
            let card = try #require(
                TestEntries.cards([place, bare, name], typed: "rose").last)
            #expect(card.lines.last == "Name · surname")
            #expect(card.ownPronunciation?.sourceNames == sources)
        }
    }

    @Test
    internal func `REQ-UI-9 a second spelling is not listed beside a split word (viz.)`() throws {
        let viz = try [
            Self.word("viz", [.adverb], ["vɪz"], detail: "namely"),
            Self.word("viz", [.noun], ["vɪʒ"], detail: "a picture of data"),
        ]
        let plain = try TestEntries.said("viz.", .word, ["vɪz"])
        #expect(TestEntries.cards(viz + [plain], typed: "viz").map(\.spelling) == ["viz", "viz"])
        // One that says which use it is needs the same use, and one with a detail the same detail.
        let noun = try Self.word("viz.", [.noun], ["vɪz"], detail: nil)
        let adverb = try Self.word("viz.", [.adverb], ["vɪz"], detail: nil)
        let short = try Self.word("viz.", [], ["vɪz"], detail: "short for videlicet")
        for (other, count) in [(noun, 3), (adverb, 2), (short, 3)] {
            #expect(TestEntries.cards(viz + [other], typed: "viz").count == count)
        }
        // Its other sounds must be on the cards too, whichever has them.
        let known = try TestEntries.said("viz.", .word, ["vɪz", "vɪʒ"])
        #expect(TestEntries.cards(viz + [known], typed: "viz").count == 2)
        let more = try TestEntries.said("viz.", .word, ["vɪz", "vaɪz"])
        #expect(
            Self.respellings(TestEntries.cards(viz + [more], typed: "viz"))
                == [["VIZ"], ["VIZH"], ["VIZ", "VĪZ"]])
    }

    @Test
    internal func `REQ-REV-12 the review's cards are those its answers were asked about (D-521)`()
        throws
    {
        let review = CardBuilder(sources: TestEntries.sources, isForReview: true)
        // D-521: *Dont*, which only the AI gives, stood before the word.
        let word = try TestEntries.said("don't", .word, ["doʊnt"])
        let name = try Pronunciation(
            ipa: "dɑnt",
            language: .americanEnglish,
            label: .aiAnswer,
            sources: [.generated],
            confidence: 0.5,
            reviewed: false
        )
        let rare = try Entry(spelling: "Dont", kind: .name, pronunciations: [name])
        let entries = [word, rare]
        #expect(Self.respellings(review.cards(for: entries, typed: "dont")).first == ["DAHNT"])
        #expect(Self.respellings(TestEntries.cards(entries, typed: "dont")).first == ["DOHNT"])
        // D-498: a surname was on the card of the small word that is said as it can be.
        let yang = try [
            TestEntries.said("yang", .word, ["jæŋ"]),
            TestEntries.said("Yang", .name, ["jɑŋ", "jæŋ"], "", detail: "surname"),
        ]
        #expect(
            Self.respellings(review.cards(for: yang, typed: "yang")) == [["YANG", "YAHNG"]])
        #expect(
            Self.respellings(TestEntries.cards(yang, typed: "yang"))
                == [["YANG"], ["YAHNG", "YANG"]])
    }
}
