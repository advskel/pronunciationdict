import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the cards a result shows (REQ-UI-9 to REQ-UI-12).
@Suite(.timeLimit(.minutes(1)))
internal struct CardBuilderTests {
    /// The cards for a query in the fixture dictionary.
    ///
    /// - Parameter query: The query.
    /// - Returns: The cards.
    /// - Throws: An error if the fixture cannot be read.
    internal static func fixtureCards(_ query: String) async throws -> [EntryCard] {
        let dictionary = try await FixtureDictionary.opened()
        let entries = try await ExactLookup(reader: dictionary.reader).sortedEntries(for: query)
        return CardBuilder(sources: dictionary.sources).cards(for: entries, typed: query)
    }

    /// The cards for entries made in a test, for a query none of them is spelled as.
    ///
    /// - Parameter entries: The entries, in `sort` order.
    /// - Returns: The cards.
    private static func cards(_ entries: [Entry]) -> [EntryCard] {
        CardBuilder(sources: TestEntries.sources).cards(for: entries, typed: "")
    }

    @Test
    internal func `REQ-UI-10 a place's card has its kind, context, detail, and pronunciation`()
        async throws
    {
        let cards = try await Self.fixtureCards("peabody")
        #expect(cards.map(\.position) == [0, 1])
        let place = try #require(cards.last)
        #expect(place.spelling == "Peabody")
        #expect(place.kinds == [.place])
        #expect(place.context == "Peabody, Massachusetts")
        #expect(place.detail == "City in Massachusetts, United States")
        let common = try #require(place.pronunciations.first)
        #expect(common.label == .common)
        #expect(common.ipa == "ˈpibədi")
        #expect(common.respelling?.text == "PEE-buh-dee")
        #expect(common.languageName == nil)
        #expect(common.sourceNames == ["Wikipedia"])
        #expect(common.flags.isEmpty)
        // D-159: the pronunciation links to its article.
        #expect(common.wikipediaArticles.map(\.title) == ["Peabody, Massachusetts"])
    }

    @Test
    internal func `REQ-UI-11 a word's pronunciations keep their order, labels, and notes`()
        async throws
    {
        let lead = try #require(try await Self.fixtureCards("lead").first)
        #expect(lead.kinds == [.word])
        #expect(lead.context.isEmpty)
        #expect(lead.detail == nil)
        #expect(lead.pronunciations.map(\.label) == [.common, .also])
        #expect(lead.pronunciations.map(\.note) == ["noun, verb", "noun: metal"])
        #expect(lead.pronunciations.map(\.ipa) == ["lid", "lɛd"])
        #expect(
            lead.pronunciations.first?.sourceNames == ["Misaki (gold)", "AmEPD", "CMUdict"])
        let name = try #require(try await Self.fixtureCards("adams").first)
        #expect(name.kinds == [.name])
        #expect(name.detail == "surname and given name")
    }

    @Test
    internal func `REQ-UITEST-1 a word whose sound depends on its use has a card for each`()
        async throws
    {
        let read = try await Self.fixtureCards("read")
        #expect(read.map { $0.pronunciations.map(\.ipa) } == [["ɹid"], ["ɹɛd"]])
        #expect(read.map(\.lines) == [["Word · verb"], ["Word · past tense"]])
        #expect(read.map { $0.pronunciations.map(\.note) } == [[nil], [nil]])
    }

    @Test
    internal func `REQ-PROD-4 a Wiktionary loanword shows its American and original forms`()
        async throws
    {
        let croissant = try #require(try await Self.fixtureCards("croissant").first)
        let labels = croissant.pronunciations.map(\.label)
        #expect(labels == [.american, .american, .american, .original])
        #expect(croissant.pronunciations.last?.languageName == "French")
        #expect(croissant.pronunciations.last?.sourceNames == ["Wiktionary"])
    }

    @Test
    internal func `REQ-UI-11 an original language has its name and no respelling`()
        async throws
    {
        let gnocchi = try #require(try await Self.fixtureCards("gnocchi").first)
        let american = try #require(gnocchi.pronunciations.first)
        #expect(american.label == .american)
        #expect(american.respelling != nil)
        let original = try #require(gnocchi.pronunciations.first { $0.label == .original })
        #expect(gnocchi.pronunciations.last == original)
        #expect(original.ipa == "ˈɲɔk.ki")
        #expect(original.languageName == "Italian")
        #expect(original.respelling == nil)
        // D-334: an original-language pronunciation is never spoken.
        #expect(original.americanIPA == nil)
        #expect(american.americanIPA != nil)
        #expect(original.note == nil)
        // D-126: an original-language pronunciation shows its sources too.
        #expect(original.sourceNames == ["Wiktionary"])
        let lodz = try #require(try await Self.fixtureCards("lodz").first)
        #expect(lodz.pronunciations.last?.languageName == "Polish")
    }

    @Test
    internal func `D-443 a card says which letters have a line under them`() async throws {
        let either = try #require(try await Self.fixtureCards("either").first)
        let respelling = try #require(either.pronunciations.first?.respelling)
        #expect(respelling.text == "EE-ther")
        #expect(respelling.runs.map(\.letters) == ["EE-", "th", "er"])
        #expect(respelling.runs.map(\.isUnderlined) == [false, true, false])
    }

    @Test
    internal func `REQ-UI-12 an AI answer may be wrong, and keeps its source`() async throws {
        let rizz = try #require(try await Self.fixtureCards("rizz").first)
        let answer = try #require(rizz.pronunciations.first)
        #expect(answer.label == .aiAnswer)
        #expect(answer.flags == [.mayBeWrong])
        #expect(answer.sourceNames == ["AI answers"])
        #expect(answer.respelling?.text == "RIZ")
    }

    @Test
    internal func `REQ-UI-12 an override answer is checked, and keeps its source`() async throws {
        let worcester = try #require(try await Self.fixtureCards("worcester").first)
        let local = try #require(worcester.pronunciations.first)
        #expect(local.flags == [.checked])
        #expect(local.sourceNames == ["Override list", "Wikipedia"])
        #expect(local.wikipediaArticles.map(\.title) == ["Worcester, Massachusetts"])
        #expect(local.respelling?.text == "WUUSS-ter")
    }

    @Test
    internal func `D-320 an original-language AI answer may be wrong, a reviewed one not`() throws {
        let american = try TestEntries.american(
            "ˈnoʊki", ["generated"], label: .aiAnswer, note: nil)
        let generated = try Pronunciation(
            ipa: "ˈɲɔk.ki",
            language: try #require(LanguageTag("it")),
            label: .original,
            sources: [SourceCode(rawValue: "generated")],
            confidence: 0.9,
            reviewed: false
        )
        let unreviewed = try #require(
            Self.cards([TestEntries.entry("gnoki", .word, [american, generated])]).first)
        #expect(unreviewed.pronunciations.map(\.flags) == [[.mayBeWrong], [.mayBeWrong]])
        let reviewed = try TestEntries.original("ˈɲɔk.ki", "it", note: nil)
        let card = try #require(
            Self.cards([TestEntries.entry("gnoki", .word, [american, reviewed])]).first)
        #expect(card.pronunciations.last?.flags.isEmpty == true)
    }

    @Test
    internal func `REQ-UI-12 a guess may be wrong`() throws {
        let guess = try TestEntries.american("blɔɹp", ["cmudict"], label: .guess, note: nil)
        let card = try #require(Self.cards([TestEntries.entry("blorp", .word, [guess])]).first)
        #expect(card.pronunciations.first?.flags == [.mayBeWrong])
    }

    @Test
    internal func `REQ-UI-11 an original-language pronunciation shows no note (R1-28)`() throws {
        let original = try TestEntries.original("ʁoz", "fr", note: "the flower")
        let card = try #require(
            Self.cards([TestEntries.entry("rose", .word, [original])]).first)
        let shown = try #require(card.pronunciations.first)
        #expect(shown.note == nil)
        #expect(shown.respelling == nil)
        #expect(shown.languageName == "French")
        let american = try TestEntries.american("ɹoʊz", ["amepd"], label: .common, note: "noun")
        let word = try #require(Self.cards([TestEntries.entry("rose", .word, [american])]).first)
        #expect(word.pronunciations.first?.note == "noun")
    }

    @Test(arguments: [EntryKind.person, .organization, .topic, .place])
    internal func `REQ-UI-10 a specific entry's card has its kind and context (R1-28)`(
        _ kind: EntryKind
    ) throws {
        let entry = try TestEntries.entry(
            "Rose",
            kind,
            [TestEntries.american("ɹoʊz", ["wikipedia"])],
            context: "Rose Hill",
            detail: "a detail"
        )
        let card = try #require(Self.cards([entry]).first)
        #expect(card.kinds == [kind])
        #expect(card.context == "Rose Hill")
        #expect(card.detail == "a detail")
    }

    @Test(arguments: [PronunciationLabel.own, .derived, .local, .american])
    internal func `REQ-UI-12 other labels add no mark and keep their respelling (R1-28)`(
        _ label: PronunciationLabel
    ) throws {
        let pronunciation = try TestEntries.american("ɹoʊz", ["amepd"], label: label, note: nil)
        let card = try #require(
            Self.cards([TestEntries.entry("rose", .word, [pronunciation])]).first)
        let shown = try #require(card.pronunciations.first)
        #expect(shown.label == label)
        #expect(shown.flags.isEmpty)
        #expect(shown.respelling?.text == "ROHZ")
    }

    @Test
    internal func `REQ-UI-12 an unknown source shows its code, after the ranked ones`() throws {
        let pronunciation = try TestEntries.american("ɹoʊz", ["zz_new", "cmudict"])
        let card = try #require(
            Self.cards([TestEntries.entry("rose", .word, [pronunciation])]).first)
        #expect(card.pronunciations.first?.sourceNames == ["CMUdict", "zz_new"])
    }

    @Test
    internal func `D-248 a built pronunciation is never checked, though its base was`() throws {
        let palmer = try TestEntries.entry(
            "Palmer", .name, [TestEntries.american("ˈpɑmɚ", ["override", "cmudict"])])
        let built = try #require(
            WordForms.inflection(spelling: "Palmers", base: palmer, ending: .plural))
        let card = try #require(Self.cards([built]).first)
        #expect(card.pronunciations.first?.flags.isEmpty == true)
        #expect(card.pronunciations.first?.sourceNames == ["Override list", "CMUdict"])
        #expect(card.builtFrom == ["Palmer"])
        #expect(Self.cards([palmer]).first?.builtFrom.isEmpty == true)
    }

    @Test(arguments: [
        ("generated", PronunciationLabel.aiAnswer, false), ("cmudict", .common, true),
    ])
    internal func `D-535 a sound built with an AI's answer warns as the answer does`(
        source: String, label: PronunciationLabel, isReviewed: Bool
    ) throws {
        let part = try Entry(
            spelling: "Woods",
            kind: .name,
            pronunciations: [
                try Pronunciation(
                    ipa: "wʊdz",
                    language: .americanEnglish,
                    label: label,
                    sources: [SourceCode(rawValue: source)],
                    confidence: 0.9,
                    reviewed: isReviewed
                )
            ])
        let first = try TestEntries.said("fire", .word, ["ˈfaɪɚ"])
        let built = try #require(
            WordForms.compound(spelling: "firewoods", first: first, second: part))
        let card = try #require(TestEntries.cards([built]).first)
        let sound = try #require(card.ownPronunciation)
        #expect(sound.label == .derived)
        #expect(sound.flags == (isReviewed ? [] : [.mayBeWrong]))
        #expect(
            String(localized: DisplayTexts.text(of: .mayBeWrong, on: sound))
                == "AI answer, may be wrong")
    }
}
