import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the lines of what a card names (REQ-UI-10, REQ-A11Y-1, D-396, D-406).
internal struct DisplayTextsMeaningsTests {
    /// The one card of some meanings of a spelling, all said alike.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - meanings: Each entry's kind, context, and detail, and whether the AI wrote it.
    /// - Returns: The card.
    /// - Throws: `EntryError` if an entry breaks a rule.
    private static func card(_ spelling: String, _ meanings: CardMeaning...) throws -> EntryCard {
        let entries = try meanings.map { meaning in
            try Entry(
                spelling: spelling,
                kind: meaning.kind,
                pronunciations: [TestEntries.american("ɹoʊz", ["wikipedia"])],
                context: meaning.context,
                detail: meaning.detail,
                isDetailFromAI: meaning.isDetailFromAI
            )
        }
        return try #require(TestEntries.cards(entries).first)
    }

    /// The line and the detail line of a card with one meaning.
    ///
    /// - Parameters:
    ///   - card: The card.
    ///   - reading: Whether they are shown or spoken.
    /// - Returns: The lines.
    /// - Throws: An issue when the card has more meanings.
    private static func lines(
        _ card: EntryCard, _ reading: DisplayTexts.Reading = .shown
    ) throws -> [String] {
        let only = try #require(card.onlyMeaning)
        let line = try #require(card.names.first)
        let title = DisplayTexts.title(of: only, reading)
        return [
            ([DisplayTexts.tag(of: line)] + [title].compactMap(\.self)).joined(separator: " · ")
        ]
            + [DisplayTexts.detail(of: only, reading)].compactMap(\.self)
    }

    @Test
    internal func `REQ-UI-10 a card with one meaning has its kind and context, then its detail`()
        throws
    {
        let place = try Self.card(
            "Peabody", CardMeaning(kind: .place, context: "Peabody, Massachusetts", detail: "City"))
        #expect(try Self.lines(place) == ["Place · Peabody, Massachusetts", "City"])
        #expect(try Self.lines(Self.card("rose", CardMeaning(kind: .word))) == ["Word"])
        // A detail takes the place of an empty context, and is not shown twice.
        let name = try Self.card(
            "Adams", CardMeaning(kind: .name, detail: "surname and given name"))
        #expect(try Self.lines(name) == ["Name · surname and given name"])
    }

    @Test
    internal func `REQ-UI-10 a context that is the spelling gives way to the detail`() throws {
        let texas = try Self.card(
            "Texas", CardMeaning(kind: .place, context: "Texas", detail: "U.S. state"))
        #expect(try Self.lines(texas) == ["Place · U.S. state"])
        // Capitals and accents do not make it another name.
        let sao = try Self.card(
            "São Paulo", CardMeaning(kind: .place, context: "Sao paulo", detail: "City in Brazil"))
        #expect(try Self.lines(sao) == ["Place · City in Brazil"])
        // With no detail the context is all there is.
        #expect(
            try Self.lines(Self.card("Lima", CardMeaning(kind: .place, context: "Lima"))) == [
                "Place · Lima"
            ])
    }

    @Test
    internal func `REQ-UI-10 a fictional name shows its series, then its detail`() throws {
        let pikachu = try Self.card(
            "Pikachu", CardMeaning(kind: .fiction, context: "Pokémon", detail: "Electric Pokémon"))
        #expect(try Self.lines(pikachu) == ["Fiction · Pokémon", "Electric Pokémon"])
        // The series stays even where it is the spelling.
        let shrek = try Self.card(
            "Shrek", CardMeaning(kind: .fiction, context: "Shrek", detail: "Ogre"))
        #expect(try Self.lines(shrek) == ["Fiction · Shrek", "Ogre"])
        let both = try Self.card(
            "Pikachu",
            CardMeaning(kind: .fiction, context: "Pokémon", detail: "Electric Pokémon"),
            CardMeaning(kind: .word)
        )
        #expect(both.lines == ["Fiction · Pokémon", "Word"])
    }

    @Test
    internal func `REQ-UI-10 a person of whom nothing is said is not listed beside a name`()
        throws
    {
        let name = CardMeaning(kind: .name, detail: "surname")
        let person = CardMeaning(kind: .person)
        #expect(try Self.card("Gandhi", person, name).lines == ["Name · surname"])
        // Without a name, or with something to say, the line stays.
        #expect(try Self.card("Gandhi", person).lines == ["Person"])
        let leader = CardMeaning(kind: .person, context: "Indira Gandhi")
        #expect(
            try Self.card("Gandhi", person, leader, name).lines == [
                "Person · Indira Gandhi", "Name · surname",
            ])
    }

    @Test
    internal func `REQ-UI-10 a kind's line names at most three meanings, and a button the rest`()
        throws
    {
        let names = ["Al", "Bo", "Cy", "Di", "Ed"]
        let people = try names.map { name in
            try TestEntries.said("Rose", .person, ["ɹoʊz"], "\(name) Rose", detail: "of \(name)")
        }
        let word = try TestEntries.said("Rose", .word, ["ɹoʊz"])
        let place = try TestEntries.said("Rose", .place, ["ɹoʊz"], "Rose Hill")
        let card = try #require(TestEntries.cards([word] + people + [place]).first)
        #expect(card.lines == ["Word", "Person · Al Rose; Bo Rose; Cy Rose", "Place · Rose Hill"])
        #expect(card.names.map(\.hiddenCount) == [0, 2, 0])
        #expect(card.onlyMeaning == nil)
        let line = card.names[1]
        #expect(DisplayTexts.moreButton(for: line) == "2 more")
        // REQ-A11Y-1: VoiceOver says which list the button opens or closes.
        #expect(DisplayTexts.spokenListButton(for: line, isOpen: false) == "2 more, Person")
        #expect(DisplayTexts.spokenListButton(for: line, isOpen: true) == "Show less, Person")
        #expect(try DisplayTextsTests.shown(DisplayTexts.showLess) == "Show less")
        // The full list has every meaning with its detail.
        #expect(line.meanings.map { DisplayTexts.title(of: $0) } == names.map { "\($0) Rose" })
        #expect(line.meanings.map { DisplayTexts.detail(of: $0) } == names.map { "of \($0)" })
        // P-CAT-7: three need no button.
        let three = try #require(TestEntries.cards(Array(people.prefix(3))).first)
        #expect(three.names.map(\.hiddenCount) == [0])
    }

    @Test
    internal func `REQ-UI-10 a meaning that is only its kind hides beside another of the kind`()
        throws
    {
        let brands = try Self.card(
            "Rose", CardMeaning(kind: .brand), CardMeaning(kind: .brand, context: "Rose Inc."))
        #expect(try Self.lines(brands) == ["Brand · Rose Inc."])
        // Another kind does not hide it, and one of two such stays.
        let word = try Self.card(
            "Rose", CardMeaning(kind: .brand, context: "Rose Inc."), CardMeaning(kind: .word))
        #expect(word.lines == ["Brand · Rose Inc.", "Word"])
        #expect(
            try Self.lines(Self.card("Rose", CardMeaning(kind: .word), CardMeaning(kind: .word)))
                == ["Word"])
        // Two surnames that differ only in accents read the same, once.
        let jose = try Self.card(
            "Jose",
            CardMeaning(kind: .name, detail: "surname"),
            CardMeaning(kind: .name, detail: "surname")
        )
        #expect(try Self.lines(jose) == ["Name · surname"])
        #expect(jose.entries.count == 2)
    }

    @Test
    internal func `REQ-UI-10 meanings that read alike on the card are one (Dewar's)`()
        throws
    {
        let maker = "Scotch whisky maker"
        let named = CardMeaning(kind: .brand, context: "Dewar's", detail: maker)
        let plain = CardMeaning(kind: .brand, detail: maker)
        for meanings in [(named, plain), (plain, named)] {
            let card = try Self.card("Dewar's", meanings.0, meanings.1)
            #expect(try Self.lines(card) == ["Brand · \(maker)"])
            #expect(card.entries.count == 2)
        }
        // The AI's mark, or a series beside the detail, reads otherwise.
        let marked = CardMeaning(kind: .brand, detail: maker, isDetailFromAI: true)
        #expect(
            try Self.card("Dewar's", named, marked).lines == ["Brand · \(maker); \(maker) (AI)"])
        let ogre = try Self.card(
            "Shrek",
            CardMeaning(kind: .fiction, context: "Shrek", detail: "Ogre"),
            CardMeaning(kind: .fiction, context: "Shrek", detail: "Film")
        )
        #expect(ogre.names.first?.meanings.count == 2)
    }

    @Test
    internal func `D-406 a detail the AI wrote is marked wherever it shows, and no other is`()
        throws
    {
        let germany = try Self.card(
            "Germany", CardMeaning(kind: .place, detail: "Country in Europe", isDetailFromAI: true))
        #expect(try Self.lines(germany) == ["Place · Country in Europe (AI)"])
        #expect(try Self.lines(germany, .spoken) == ["Place · Country in Europe, written by AI"])
        let beside = try Self.card(
            "Rose",
            CardMeaning(
                kind: .fiction, context: "Titanic", detail: "A passenger", isDetailFromAI: true))
        #expect(try Self.lines(beside) == ["Fiction · Titanic", "A passenger (AI)"])
        #expect(try Self.lines(beside, .spoken).last == "A passenger, written by AI")
        let several = try Self.card(
            "Rose",
            CardMeaning(kind: .place, detail: "Town", isDetailFromAI: true),
            CardMeaning(kind: .brand, context: "Rose Inc.", detail: "Maker", isDetailFromAI: true)
        )
        #expect(several.lines == ["Place · Town (AI)", "Brand · Rose Inc."])
        // From a source, the same card has no mark, shown or spoken.
        let sourced = try Self.card(
            "Germany", CardMeaning(kind: .place, detail: "Country in Europe"))
        #expect(try Self.lines(sourced) == ["Place · Country in Europe"])
        #expect(try Self.lines(sourced, .spoken) == ["Place · Country in Europe"])
    }

    @Test
    internal func `REQ-UI-14 the copied line has the context of a card that names one thing`()
        throws
    {
        let said = "/ɹoʊz/, ROHZ"
        let place = try Self.card(
            "Rose", CardMeaning(kind: .place, context: "Rose, Ohio", detail: "Town"))
        #expect(DisplayTexts.copiedLine(of: place) == "Rose (Rose, Ohio): \(said)")
        let spelling = try Self.card(
            "Rose", CardMeaning(kind: .place, context: "Rose", detail: "Town"))
        #expect(DisplayTexts.copiedLine(of: spelling) == "Rose: \(said)")
        let two = try Self.card(
            "Rose", CardMeaning(kind: .place, context: "Rose, Ohio"), CardMeaning(kind: .word))
        #expect(DisplayTexts.copiedLine(of: two) == "Rose: \(said)")
    }

    @Test
    internal func `REQ-UI-15 a built card names its parts in their own line, not after its kind`()
        throws
    {
        let walk = try TestEntries.entry("walk", .word, [TestEntries.american("wɔk", ["cmudict"])])
        let built = try #require(
            WordForms.inflection(spelling: "walks", base: walk, ending: .plural))
        let card = try #require(TestEntries.cards([built]).first)
        #expect(try Self.lines(card) == ["Word"])
        #expect(card.builtFrom == ["walk"])
    }
}
