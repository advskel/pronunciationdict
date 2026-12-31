import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of clear cards: whose each sound is, tags with parts of speech, and what is not shown
/// (REQ-UI-10, REQ-UI-11, REQ-UI-14, D-430, D-431, D-440).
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

    @Test
    internal func `REQ-UI-10 each use said its own way has a card with its part of speech`()
        throws
    {
        let affect = TestEntries.cards([
            try Self.word("affect", [.verb], ["əˈfɛkt"], hint: nil),
            try Self.word("affect", [.noun], ["ˈæfɛkt"], hint: nil),
        ])
        #expect(affect.map(\.lines) == [["Word · verb"], ["Word · noun"]])
        #expect(DisplayTexts.copiedLine(of: affect[0]) == "affect (verb): /əˈfɛkt/, uh-FEKT")
        // D-437: the hint stands after the part of speech, in parentheses (D-440).
        let bass = TestEntries.cards([
            try Self.word("bass", [.noun], ["bæs"], hint: "fish"),
            try Self.word("bass", [.noun], ["beɪs"], hint: "sound"),
            try TestEntries.said("Bass", .name, ["bæs"], "", detail: "surname"),
        ])
        #expect(
            bass.map(\.lines) == [
                ["Word · noun (fish)", "Name · surname"], ["Word · noun (sound)"],
            ])
        #expect(
            bass[0].names.map { DisplayTexts.mainTitle(of: $0) } == [
                "noun (fish)", "Bass · surname",
            ])
        #expect(DisplayTexts.spokenLine(of: bass[0].names[0]) == "Word, noun (fish)")
        #expect(DisplayTexts.copiedLine(of: bass[0]) == "bass (noun): /bæs/, BASS")
        let read = TestEntries.cards([
            try Self.word("read", [.verb], ["ɹid"], hint: nil),
            try Self.word("read", [.verb, .past], ["ɹɛd"], hint: nil),
        ])
        #expect(read.map(\.lines) == [["Word · verb"], ["Word · past tense"]])
        #expect(DisplayTexts.spokenLine(of: read[1].names[0]) == "Word, past tense")
    }

    @Test(arguments: [
        ([PronunciationTag.noun], "noun"), ([.noun, .adjective], "noun, adjective"),
        ([.preposition, .adverb, .adjective], "preposition, adverb, adjective"),
        // A form of a verb says by itself that the word is one.
        ([.verb, .past], "past tense"), ([.verb, .pastParticiple], "past participle"),
        ([.verb, .present], "present tense"), ([.noun, .verb, .past], "noun, past tense"),
        ([.verb, .past, .adjective], "past tense, adjective"),
    ])
    internal func `D-440 the tag is the kind alone, and the parts of speech stand beside it`(
        _ sense: [PronunciationTag], _ text: String
    ) {
        let line = KindMeanings(kind: .word, meanings: [], uses: [WordUse(sense: sense)])
        #expect(DisplayTexts.tag(of: line) == "Word")
        #expect(DisplayTexts.uses(of: line) == text)
        #expect(DisplayTexts.mainTitle(of: line) == text)
        #expect(DisplayTexts.underTitle(of: line) == nil)
        #expect(DisplayTexts.spokenLine(of: line) == "Word, \(text)")
        #expect(DisplayTexts.spokenHead(of: line) == "Word, \(text)")
        #expect(DisplayTexts.spokenListButton(for: line, isOpen: true) == "Show less, Word")
    }

    @Test
    internal func `D-530 a name on a small word's card shows its capitals beside its tag`() throws {
        let sound = ["ˈpoʊlɪʃ"]
        let entries = [
            try TestEntries.said("polish", .word, sound),
            try TestEntries.said("Polish", .name, sound, "", detail: "surname"),
            try TestEntries.said("Polish", .brand, sound),
            try TestEntries.said("Polish", .place, sound, "Polish Mountain"),
            try TestEntries.said("POLISH", .fiction, sound, "A Series"),
        ]
        let card = try #require(TestEntries.cards(entries).first)
        #expect(card.spelling == "polish")
        #expect(
            card.names.map { DisplayTexts.mainTitle(of: $0) } == [
                nil, "Polish · surname", "Polish", "Polish Mountain", "POLISH · A Series",
            ])
        #expect(
            card.names.map { DisplayTexts.spokenLine(of: $0) } == [
                "Word", "Name, Polish, surname", "Brand, Polish", "Place, Polish Mountain",
                "Fiction, POLISH, A Series",
            ])
        #expect(DisplayTexts.headTitle(of: card.names[1]) == "Polish")
        #expect(DisplayTexts.spokenHead(of: card.names[1]) == "Name, Polish")
        #expect(DisplayTexts.headTitle(of: card.names[3]) == nil)
        // A card whose spelling is the name's own does not repeat it, nor does a word say its own.
        let name = try #require(
            TestEntries.cards([entries[1], entries[0]], typed: "Polish").first)
        #expect(name.spelling == "Polish")
        #expect(name.names.map { DisplayTexts.mainTitle(of: $0) } == ["surname", nil])
    }

    @Test
    internal func `D-440 a card has one word line, its uses joined by commas`() throws {
        // *address* the noun is said both ways, the verb one: one card, whose other sound says
        // that it is the noun's (D-412).
        let address = TestEntries.cards([
            try Self.word("address", [.verb], ["əˈdɹɛs"], hint: nil),
            try Self.word("address", [.noun], ["ˈædɹɛs", "əˈdɹɛs"], hint: nil),
        ])
        #expect(address.map(\.lines) == [["Word · verb, noun"]])
        #expect(address[0].otherSounds.map(\.whose) == [["noun"]])
        #expect(address[0].onlyMeaning == nil)
        #expect(DisplayTexts.copiedLine(of: address[0]).hasPrefix("address (verb, noun): "))
        let sound = ["ɹɛd"]
        let uses = [
            try Self.word("red", [.verb], sound, hint: nil),
            try Self.word("red", [.noun, .adjective], sound, hint: "metal"),
            try Self.word("red", [.verb, .past], sound, hint: nil),
            try TestEntries.said("Red", .name, sound, "", detail: "surname"),
            try Self.word("red", [.noun], sound, hint: "a color, or a wine"),
            try Self.word("red", [.verb], sound, hint: nil),
        ]
        let card = try #require(TestEntries.cards(uses).first)
        // "verb" stays beside "past tense" when a use of its own is the plain verb.
        #expect(
            card.lines == [
                "Word · verb, noun, adjective (metal), past tense, noun (a color, or a wine)",
                "Name · surname",
            ])
    }

    @Test
    internal func `D-440 an article explains a noun, and any other is named under the line`()
        throws
    {
        // The title's own part in parentheses is the explainer, its description stands under.
        let mate = try #require(
            TestEntries.cards([
                try Self.word("mate", [.noun], ["ˈmɑteɪ"], hint: nil),
                try TestEntries.said("mate", .word, ["ˈmɑteɪ"], "Mate (drink)", detail: "Herbal"),
                try TestEntries.said("mate", .word, ["ˈmɑteɪ"], "Yerba mate", detail: "Plant"),
            ]).first?.names.first)
        #expect(DisplayTexts.mainTitle(of: mate) == "noun (drink)")
        #expect(DisplayTexts.underTitle(of: mate) == "Herbal; also Yerba mate")
        #expect(DisplayTexts.spokenLine(of: mate) == "Word, noun (drink), Herbal; also Yerba mate")
        // A title that is another name stands whole; "(1)" of another title is no part of it.
        let won = try #require(
            TestEntries.cards([
                try Self.word("won", [.noun], ["wɑn"], hint: nil),
                try TestEntries.said("won", .word, ["wɑn"], "Korean won (1902)", detail: "Money"),
            ]).first?.names.first)
        #expect(DisplayTexts.mainTitle(of: won) == "noun (Korean won (1902))")
        // The article that says what the hint says is that use; another is not.
        for (title, under) in [("Bass (sound)", "Tone"), ("Bass (voice)", "also Bass (voice)")] {
            let bass = try #require(
                TestEntries.cards([
                    try Self.word("bass", [.noun], ["beɪs"], hint: "sound"),
                    try TestEntries.said("bass", .word, ["beɪs"], title, detail: "Tone"),
                ]).first?.names.first)
            #expect(DisplayTexts.mainTitle(of: bass) == "noun (sound)")
            #expect(DisplayTexts.underTitle(of: bass) == under)
        }
        // A verb is no thing: its article is named under it.
        let winding = try #require(
            TestEntries.cards([
                try Self.word("winding", [.verb], ["ˈwaɪndɪŋ"], hint: nil),
                try TestEntries.said(
                    "winding", .word, ["ˈwaɪndɪŋ"], "Winding hole", detail: "Part of a canal"),
            ]).first?.names.first)
        #expect(DisplayTexts.mainTitle(of: winding) == "verb")
        #expect(DisplayTexts.underTitle(of: winding) == "also Winding hole")
    }

    @Test
    internal func `D-406 an explainer the AI wrote is marked wherever it shows`() {
        let use = WordUse(sense: [.noun], explainer: "where one lives", isExplainerFromAI: true)
        let line = KindMeanings(
            kind: .word, meanings: [], uses: [use, WordUse(sense: [.verb], explainer: "speak to")])
        #expect(
            DisplayTexts.mainTitle(of: line) == "noun (where one lives) (AI), verb (speak to)")
        #expect(
            DisplayTexts.spokenLine(of: line)
                == "Word, noun (where one lives), written by AI, verb (speak to)")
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
        let pronunciations = try sounds.map { sound in
            let label: PronunciationLabel = sound == sounds[0] ? .common : .also
            return try TestEntries.american(sound, ["wikipedia"], label: label, note: nil)
        }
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
}
