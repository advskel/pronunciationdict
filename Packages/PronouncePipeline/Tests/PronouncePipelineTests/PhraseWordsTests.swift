import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the phrases in which Moby says a word as nobody says it alone (REQ-REV-15, D-466).
internal struct PhraseWordsTests {
    /// The words of the tests' phrases, as other sources say them alone.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func words() throws -> [Entry] {
        [
            try SpellingReviewFixture.entry("best", .word, [("bɛst", ["misaki_gold"])]),
            try SpellingReviewFixture.entry(
                "man", .word, [("mæn", ["misaki_gold", "moby"]), ("mɑn", ["moby"])]),
            try SpellingReviewFixture.entry("Fine", .name, [("fin", ["cmudict"])]),
            try SpellingReviewFixture.entry("fine", .word, [("faɪn", ["cmudict"])]),
            try SpellingReviewFixture.entry(
                "Roman", .word, [("ˈɹoʊmən", ["cmudict"]), ("ˈɹɑmən", ["wiktionary"])]),
        ]
    }

    /// The ways to say a phrase with its words as they are said alone.
    ///
    /// - Parameters:
    ///   - phrase: The phrase.
    ///   - ipa: Its first sound.
    ///   - sources: The sources of the sound.
    /// - Returns: The ways.
    /// - Throws: `EntryError`.
    private static func usual(_ phrase: String, _ ipa: String, _ sources: [String] = ["moby"])
        throws -> [String]
    {
        PhraseWords(try words())
            .usualSounds(of: try SpellingReviewFixture.entry(phrase, .word, [(ipa, sources)]))
            .map(\.text)
    }

    /// What a review asks of one phrase beside the words, by how the first reviewer says it.
    ///
    /// - Parameters:
    ///   - ipa: What the first reviewer says.
    ///   - sources: The sources of the phrase's sound.
    /// - Returns: The phrase's entry and the outcome.
    /// - Throws: `EntryError`.
    private static func bestMan(said ipa: String, _ sources: [String] = ["moby"]) throws
        -> (answers: [SpellingAnswer], entries: [Entry])
    {
        let phrase = try SpellingReviewFixture.entry(
            "best man", .word, [("ˈbɛst ˈmɑn", sources)])
        let question = SpellingReviewFixture.spelling([phrase]).question
        var answer = SpellingAnswer(key: "bestman", fingerprint: question.fingerprint)
        answer.ipa = ipa
        return ([answer], [phrase] + (try words()))
    }

    @Test
    internal func `D-466 a word of a phrase that only Moby says so is said as it is alone`() throws
    {
        #expect(try Self.usual("best man", "ˈbɛst ˈmɑn") == ["ˈbɛst ˈmæn"])
        #expect(try Self.usual("best-man", "ˈbɛst ˌmɑn") == ["ˈbɛst ˌmæn"])
        // Each way to say the word alone is one.
        #expect(
            try Self.usual("Roman man", "ˈɹoʊmɑn ˈmæn") == ["ˈɹoʊmən ˈmæn", "ˈɹɑmən ˈmæn"])
        // The surname *Fine* says nothing of the word in small letters, but of a name it does.
        #expect(try Self.usual("best fine", "ˈbɛst ˈfin") == ["ˈbɛst ˈfaɪn"])
        #expect(try Self.usual("best Fine", "ˈbɛst ˈfin").isEmpty)
    }

    @Test
    internal func `D-466 other phrases are left alone`() throws {
        // As it is said alone, from another source too, with an unknown word, or not word by word.
        #expect(try Self.usual("best man", "ˈbɛst ˌmæn").isEmpty)
        #expect(try Self.usual("best man", "ˈbɛst ˈmɑn", ["cmudict", "moby"]).isEmpty)
        #expect(try Self.usual("best zorp", "ˈbɛst ˈzɔɹp").isEmpty)
        #expect(try Self.usual("best man", "ˈbɛstmɑn").isEmpty)
        #expect(try Self.usual("man", "mɑn").isEmpty)
    }

    @Test
    internal func `REQ-REV-15 a second reviewer is asked where the first says the words so`() throws
    {
        // The stress may be elsewhere, and the words may be joined.
        for said in ["ˈbɛst ˈmæn", "ˌbɛst ˈmæn", "ˈbɛst ˌmæn", "ˈbɛstˌmæn"] {
            let (answers, entries) = try Self.bestMan(said: said)
            let asked = SpellingReviewFixture.apply(entries, answers: answers)
            #expect(asked.soundLines.map(\.question.proposed) == [said])
            let agreed = SpellingReviewFixture.apply(
                entries, answers: answers, hearing: { ([$0.proposed ?? ""], nil) }, third: .notAsked
            )
            #expect(SpellingReviewFixture.sounds(agreed).first == [said])
            // One opinion changes nothing.
            let kept = SpellingReviewFixture.apply(
                entries, answers: answers, hearing: { ([$0.doubted], nil) }, third: .notAsked)
            #expect(kept.entries == entries)
        }
        // Another sound than the words have is no reason, nor is a sound that others give too.
        let (other, entries) = try Self.bestMan(said: "ˈbɛst ˈmɛn")
        #expect(SpellingReviewFixture.apply(entries, answers: other).soundLines.isEmpty)
        let (known, sure) = try Self.bestMan(said: "ˈbɛst ˈmæn", ["cmudict", "moby"])
        let lines = SpellingReviewFixture.apply(sure, answers: known).soundLines
        #expect(!lines.map(\.question.spelling).contains("best man"))
    }

    @Test
    internal func `REQ-REV-7 such a phrase behind another meaning is asked about by itself`() throws
    {
        let pair = [
            try SpellingReviewFixture.entry("Bestman", .name, [("ˈbɛstmən", ["wiktionary"])]),
            try SpellingReviewFixture.entry("best man", .word, [("ˈbɛst ˈmɑn", ["moby"])]),
        ]
        let entries = pair + (try Self.words())
        let silent = try SpellingReviewFixture.accepted(to: pair) { _ in #""order": []"# }
        let asked = SpellingReviewFixture.apply(entries, answers: [silent])
        let line = try #require(asked.sayLines.first { $0.question.spelling == "best man" })
        var answer = SpellingAnswer(key: "bestman", fingerprint: line.fingerprint)
        answer.ipa = "ˈbɛst ˈmæn"
        let changed = SpellingReviewFixture.apply(
            entries,
            answers: [silent, answer],
            hearing: { ([$0.proposed ?? ""], nil) },
            third: .notAsked
        )
        #expect(
            SpellingReviewFixture.sounds(changed).prefix(2) == [["ˈbɛstmən"], ["ˈbɛst ˈmæn"]])
    }
}
