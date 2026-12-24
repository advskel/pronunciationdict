import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of what a card says beside its other sounds, and of rules of its notes, its marks, and its
/// favorite that hold in small things (REQ-UI-10, REQ-UI-11, REQ-UI-14, REQ-USR-2).
internal struct WhoseSoundTests {
    /// A place named Rose with two sounds, each with its label.
    ///
    /// - Parameters:
    ///   - context: The context.
    ///   - own: The first sound's IPA and label.
    ///   - other: The second one's.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    private static func place(
        _ context: String,
        _ own: (String, PronunciationLabel),
        _ other: (String, PronunciationLabel)
    ) throws -> Entry {
        try TestEntries.entry(
            "Rose",
            .place,
            [own, other].map { ipa, label in
                try TestEntries.american(ipa, ["wikipedia"], label: label, note: nil)
            },
            context: context,
            detail: nil
        )
    }

    /// What the last sound of the one card of some entries says beside it.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The names.
    /// - Throws: An issue when there is no card.
    private static func whose(_ entries: [Entry]) throws -> [String] {
        try #require(TestEntries.cards(entries).first?.pronunciations.last).whose
    }

    @Test
    internal func `D-422 a sound's local mark stands once, and only where it is local`() throws {
        // The town calls both of its sounds local, and the card's own loses that label.
        let name = try TestEntries.said("Rose", .name, ["ɹoʊz"], "", detail: "surname")
        let lancaster = try Self.place("Rose, Ohio", ("ɹoʊz", .local), ("ɹoʊs", .local))
        #expect(try Self.whose([name, lancaster]) == ["Rose, Ohio (local)"])
        // This town calls only the card's own sound local, so the mark stands after its name above.
        let changi = try Self.place("Rose, Iowa", ("ɹoʊs", .common), ("ɹoʊz", .local))
        #expect(try Self.whose([name, lancaster, changi]) == ["Rose, Ohio (local)"])
        let card = try #require(TestEntries.cards([name, changi], typed: "").first)
        #expect(card.pronunciations.map(\.whose) == [[], ["Rose, Iowa"]])
        #expect(card.lines == ["Name · surname", "Place · Rose, Iowa (local)"])
        // The same of a person's own.
        let person = try TestEntries.entry(
            "Rose",
            .person,
            ["ɹoʊz", "ɹoʊs"].map { ipa in
                try TestEntries.american(ipa, ["wikipedia"], label: .own, note: nil)
            },
            context: "Ann Rose",
            detail: nil
        )
        #expect(try Self.whose([name, person]) == ["Ann Rose (own pronunciation)"])
    }

    @Test
    internal func `REQ-UI-11 a kind alone is named only when no other name is there (Salina)`()
        throws
    {
        let kansas = try TestEntries.said("Rose", .place, ["ɹoʊz"], "Rose, Kansas")
        let brand = try TestEntries.said("Rose", .brand, ["ɹoʊz", "ɹoʊs"])
        let person = try TestEntries.said("Rose", .person, ["ɹoʊz", "ɹoʊs"])
        let surname = try TestEntries.said("Rose", .name, ["ɹoʊz", "ɹoʊs"], "", detail: "surname")
        #expect(try Self.whose([kansas, brand, person, surname]) == ["surname"])
        // A name without a detail is only a kind.
        let name = try TestEntries.said("Rose", .name, ["ɹoʊz", "ɹoʊs"])
        let ann = try TestEntries.said("Rose", .person, ["ɹoʊz", "ɹoʊs"], "Ann Rose")
        #expect(try Self.whose([kansas, name, ann]) == ["Ann Rose"])
        #expect(try Self.whose([kansas, brand, name]) == ["Brand", "Name"])
        // A split word's part of speech is a name.
        let verb = try Entry(
            spelling: "rose",
            kind: .word,
            pronunciations: ["ɹoʊz", "ɹoʊs"].map { try TestEntries.american($0, ["wikipedia"]) },
            sense: [.verb]
        )
        #expect(try Self.whose([kansas, brand, verb]) == ["verb"])
        // The local mark goes with the names that stay.
        let town = try Self.place("Rose, Ohio", ("ɹoʊz", .common), ("ɹoʊs", .local))
        let local = try TestEntries.american("ɹoʊs", ["cmudict"], label: .local, note: nil)
        let village = try TestEntries.entry("Rose", .place, [local])
        #expect(try Self.whose([kansas, village, town]) == ["Rose, Ohio (local)"])
    }

    @Test
    internal func `P-CAT-7 a sound names at most three meanings that have it`() throws {
        let name = try TestEntries.said("Rose", .name, ["ɹoʊz"], "", detail: "surname")
        let people = try ["Al", "Bo", "Cy", "Di"].map { first in
            try TestEntries.said("Rose", .person, ["ɹoʊz", "ɹoʊs"], "\(first) Rose")
        }
        #expect(try Self.whose([name] + people) == ["Al Rose", "Bo Rose", "Cy Rose"])
    }

    @Test
    internal func `REQ-UI-11 a card with one meaning does not say whose a sound is`() throws {
        let cerritos = try [
            TestEntries.said("Cerritos", .place, ["səˈɹitoʊz"], "Cerritos, California"),
            TestEntries.said("Cerritos", .place, ["sɛˈɹaɪtoʊs"]),
        ]
        #expect(try Self.whose(cerritos).isEmpty)
    }

    @Test
    internal func `REQ-UI-11 a note that only ends another is left out`() throws {
        let entries = try ["fish", "noun: fish", "fish"].map { note in
            try TestEntries.entry(
                "bass",
                .word,
                [TestEntries.american("bæs", ["amepd"], label: .common, note: note)]
            )
        }
        let card = try #require(TestEntries.cards(entries).first)
        #expect(card.pronunciations.map(\.note) == ["noun: fish"])
    }

    @Test
    internal func `D-406 a detail of the AI's is marked where it stands under the title too`() {
        let line = KindMeanings(
            kind: .fiction,
            meanings: [
                CardMeaning(
                    kind: .fiction,
                    context: "Titanic",
                    detail: "Passenger (born 1895)",
                    isDetailFromAI: true)
            ])
        #expect(DisplayTexts.underTitle(of: line) == "Passenger (AI)")
        #expect(DisplayTexts.underTitle(of: line, .spoken) == "Passenger, written by AI")
    }

    @Test
    internal func `REQ-UI-14 a split word's one article does not name its card`() throws {
        let mate = try [
            Entry(
                spelling: "mate",
                kind: .word,
                pronunciations: [TestEntries.american("ˈmɑteɪ", ["wikipedia"])],
                sense: [.noun]
            ),
            TestEntries.said("mate", .word, ["ˈmɑteɪ"], "Mate (drink)", detail: "Herbal"),
        ]
        let card = try #require(TestEntries.cards(mate).first)
        #expect(card.onlyMeaning == nil)
        #expect(DisplayTexts.copiedLine(of: card) == "mate (noun): /ˈmɑteɪ/, MAH-tay")
    }

    @Test
    internal func `REQ-USR-2 a star stays on when a later dictionary writes the sound otherwise`()
        throws
    {
        for (kept, now, isOn) in [
            // ɝ and ɚ, and two that read the same (D-464).
            ("bɝˈlɪn", "bɚˈlɪn", true), ("məˈɹæn", "mʌˈɹæn", true), ("bɚˈlɪn", "ˈbɚlɪn", false),
        ] {
            let cards = try [kept, now].map { ipa in
                try #require(
                    TestEntries.cards([try TestEntries.said("Rose", .name, [ipa])]).first)
            }
            let key = try #require(FavoriteKey(card: cards[0]))
            #expect(FavoriteItem(key: key, card: cards[0]).stars(cards[1]) == isOn)
        }
    }

    @Test
    internal func `REQ-USR-2 a favorite known by its row alone is of its sound's card`() throws {
        let cards = TestEntries.cards(
            try [
                TestEntries.said("lead", .word, ["lɛd", "lid"]),
                TestEntries.said("Lead", .place, ["lid"], "Lead, South Dakota"),
            ], typed: "lead")
        for (sound, isOn) in [
            ("lɛd", [true, false]), ("lid", [false, true]), ("", [true, true]),
        ] {
            let key = FavoriteKey(spelling: "lead", kind: .word, context: "", sound: sound)
            #expect(cards.map(FavoriteItem(key: key, card: nil).stars) == isOn)
        }
    }
}
