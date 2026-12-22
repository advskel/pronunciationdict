import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what a topic becomes (REQ-CAT-5, D-399), and of which names are listed (REQ-IDX-5).
///
/// How an article joins a word is in `CategoryArticleTests`.
internal struct CategoryTopicTests {
    /// An article of Wikipedia without an infobox that decides.
    ///
    /// - Parameters:
    ///   - spelling: Its spelling.
    ///   - ipa: Its pronunciation.
    ///   - context: Its title.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func article(_ spelling: String, _ ipa: String, context: String) throws
        -> SourcedRecord
    {
        try MergeFixture.specific("wikipedia", spelling, .topic, [ipa], context: context)
    }

    @Test
    internal func `REQ-CAT-5 a topic takes its answer's kind, and a word without one`() throws {
        let result = try CategoryFixture.merge(
            [
                try Self.article("Pikachu", "ˈpikətʃu", context: "Pikachu"),
                try Self.article("Zeus", "zus", context: "Zeus"),
                try Self.article("arbitrage", "ˈɑɹbɪˌtɹɑʒ", context: "arbitrage"),
                try MergeFixture.word("cmudict", "arbitrage", ["ˈɑɹbɪˌtɹɑʒ"]),
                try Self.article("Kvass", "kvɑs", context: "Kvass"),
            ],
            CategoryFixture.Given(
                topics: [
                    TopicCategory(
                        spelling: "Pikachu",
                        context: "Pikachu",
                        kind: .fiction,
                        series: "Pokémon",
                        written: nil
                    ),
                    CategoryFixture.topic("Zeus", "Zeus", .myth),
                    CategoryFixture.topic("arbitrage", "arbitrage", .word),
                ])
        )
        #expect(
            Set(CategoryFixture.lines(result)) == [
                "Pikachu: fiction, Pokémon", "Zeus: myth, Zeus", "arbitrage: word", "Kvass: word",
            ])
        #expect(result.categoryCounts == CategoryCounts(topics: 3))
        // The topic and the word are one entry, with both sources.
        let word = try #require(MergeFixture.entry(result, "arbitrage", .word))
        #expect(word.pronunciations.first?.sources.map(\.rawValue) == ["wikipedia", "cmudict"])
        // REQ-CAT-3: only the one without an answer is asked, and the two words it makes.
        #expect(result.questions.filter { $0.list == .topicEntries }.map(\.spelling) == ["Kvass"])
    }

    @Test
    internal func `REQ-CAT-5 an article takes the capitals it has inside a sentence`() throws {
        let result = try CategoryFixture.merge(
            [
                try Self.article("Polyptoton", "ˌpɑlɪpˈtoʊtɑn", context: "Polyptoton"),
                try Self.article("Kvass", "kvɑs", context: "Kvass"),
                try Self.article("Karaoke", "ˌkɛɹiˈoʊki", context: "Karaoke"),
                try MergeFixture.word("misaki_gold", "karaoke", ["ˌkɛɹiˈoʊki"]),
            ],
            CategoryFixture.Given(
                topics: [
                    TopicCategory(
                        spelling: "Polyptoton",
                        context: "Polyptoton",
                        kind: .word,
                        series: nil,
                        written: "polyptoton"
                    ),
                    CategoryFixture.topic("Kvass", "Kvass", .word),
                    CategoryFixture.topic("Karaoke", "Karaoke", .word),
                ])
        )
        // A word that a source with capitals spells keeps its own.
        #expect(Set(result.entries.map(\.entry.spelling)) == ["polyptoton", "Kvass", "karaoke"])
    }

    @Test
    internal func `REQ-CAT-5 an article that is a name takes a name's own description`() throws {
        let article = try MergeFixture.article(
            "Jordan", .topic, context: "Jordan (name)", detail: "Name list")
        let given = CategoryFixture.Given(
            topics: [CategoryFixture.topic("Jordan", "Jordan (name)", .name)])
        #expect(
            CategoryFixture.lines(try CategoryFixture.merge([article], given))
                == ["Jordan: name, surname and given name"])
    }

    @Test
    internal func `REQ-IDX-5 a popular name of the AI answers stays listed`() throws {
        // JORDAN is the first surname, WOLDU no name of the lists.
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.name("generated", "Jordan", ["ˈdʒɔɹdən"]),
                try MergeFixture.name("generated", "Woldu", ["ˈwoʊldu"]),
            ],
            CategoryFixture.Given()
        )
        #expect(result.searchKeys.map(\.key) == ["jordan", "woldu"])
        #expect(result.searchKeys.map(\.isListed) == [true, false])
    }
}
