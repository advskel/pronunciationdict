import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the misspellings that get no entry (REQ-MRG-17, D-538).
internal struct MisspellingsTests {
    /// A line of the extract.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - tags: The tags of each sense.
    ///   - meant: The word that each sense stands for.
    /// - Returns: The line.
    private static func line(
        _ word: String, senses tags: [[String]], meaning meant: String = "rendezvous"
    ) -> Data {
        let senses = tags.map { tags in
            #"{"glosses": ["g"], "alt_of": [{"word": "\#(meant)"}], "#
                + #""tags": [\#(tags.map { "\"\($0)\"" }.joined(separator: ", "))]}"#
        }
        return Data(
            (#"{"senses": [\#(senses.joined(separator: ", "))], "pos": "noun", "#
                + #""sounds": [{"ipa": "/ˈɹɑndəˌvu/"}], "#
                + #""word": "\#(word)", "lang": "English", "lang_code": "en"}"#).utf8)
    }

    /// The spellings of a merge that knows some misspellings.
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - misspellings: The misspellings, each with the word it stands for.
    /// - Returns: The merge's result.
    /// - Throws: `PipelineError` when the merge fails.
    private static func merge(_ records: [SourcedRecord], misspellings: [String: String])
        throws -> MergeResult
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.misspellings = Misspellings(
            words: Dictionary(
                uniqueKeysWithValues: misspellings.map { (ExactText($0.key), $0.value) }))
        return try merger.merge(records)
    }

    @Test
    internal func `REQ-MRG-17 only a word whose every sense is a misspelling is one`() {
        var pass = WiktionaryEnglishPass()
        pass.read(Self.line("rendevous", senses: [["alt-of", "misspelling"]]))
        pass.read(Self.line("rendevous", senses: [["alt-of", "misspelling"]]))
        // *seperate* has an obsolete form in another entry, *calender* a sense of its own.
        pass.read(Self.line("seperate", senses: [["alt-of", "misspelling"]]))
        pass.read(Self.line("seperate", senses: [["alt-of", "obsolete"]]))
        pass.read(Self.line("calender", senses: [["alt-of", "misspelling"], []]))
        pass.read(Self.line("rendezvous", senses: [[]]))
        // Only an accent is missing.
        pass.read(
            Self.line("communiques", senses: [["misspelling"]], meaning: "communiqués"))
        // A source without capitals has *phillipines*; *juice* is a word, whatever *Juice* is.
        pass.read(Self.line("Phillipines", senses: [["alt-of", "misspelling"]]))
        pass.read(Self.line("Juice", senses: [["alt-of", "misspelling"]]))
        pass.read(Self.line("juice", senses: [[]]))
        pass.read(Self.line("XBox", senses: [["alt-of", "misspelling"]]))
        pass.read(Self.line("Xbox", senses: [[]]))
        let result = pass.result(sources: [:], names: WiktionaryNamesPass())
        #expect(
            result.misspellings.keys.map(\.text).sorted() == [
                "Juice", "Phillipines", "XBox", "phillipines", "rendevous",
            ])
        #expect(result.misspellings[ExactText("rendevous")] == "rendezvous")
    }

    @Test
    internal func `REQ-MRG-17 a misspelling gets no entry, whichever source has it`() throws {
        let merged = try Self.merge(
            [
                try MergeFixture.word("wiktionary", "rendevous", ["ˈɹɑndəˌvu"]),
                try MergeFixture.word("wiktionary", "rendezvous", ["ˈɹɑndəˌvu"]),
                try MergeFixture.word("cmudict", "goverment", ["ˈɡʌvɚmənt"]),
                try MergeFixture.word("cmudict", "goverment's", ["ˈɡʌvɚmənts"]),
                try MergeFixture.word("generated", "freind", ["fɹɛnd"]),
                try MergeFixture.name("generated", "Phillipines", ["ˈfɪləˌpinz"]),
            ],
            misspellings: [
                "rendevous": "rendezvous", "goverment": "government", "freind": "friend",
                "Phillipines": "Philippines",
            ]
        )
        #expect(merged.entries.map(\.entry.spelling) == ["rendezvous"])
        #expect(merged.misspellings.count == 5)
        // The word is found by its misspelling, and one whose word is not there finds nothing.
        #expect(merged.entries.map(\.keys) == [["rendezvous", "rendevous"]])
        #expect(merged.searchKeys.map(\.key) == ["rendevous", "rendezvous"])
        #expect(merged.searchKeys.map(\.display) == ["rendezvous", "rendezvous"])
        #expect(merged.searchKeys.map(\.isListed) == [false, true])
    }

    @Test
    internal func `REQ-MRG-17 a misspelling that another entry is found by gets no second word`()
        throws
    {
        let merged = try Self.merge(
            [
                try MergeFixture.word("moby", "beatle", ["ˈbitəl"]),
                try MergeFixture.word("moby", "beetle", ["ˈbitəl"]),
                try MergeFixture.specific(
                    "wikipedia", "Beatle", .person, ["ˈbitəl"], context: "Beatle (one)"),
            ],
            misspellings: ["beatle": "beetle"]
        )
        #expect(merged.misspellings.count == 1)
        let found = merged.entries.filter { $0.keys.contains("beatle") }
        #expect(found.map(\.entry.spelling) == ["Beatle"])
    }

    @Test
    internal func `REQ-MRG-17 a clipped word, a real name, and an override stay`() throws {
        let known = try #require(
            ["Smith", "Lima", "James", "Mary"].first { MergeFixture.names.ranks(of: $0) != nil })
        let merged = try Self.merge(
            [
                try MergeFixture.word("cmudict", "'til", ["tɪl"]),
                try MergeFixture.name("wikipedia", "Haris", ["ˈhɛɹɪs"]),
                try MergeFixture.name("generated", known, ["ˈhɛɹɪs"]),
                try MergeFixture.word("override", "supercede", ["ˌsupɚˈsid"]),
                try MergeFixture.specific(
                    "wikipedia", "Malmo", .place, ["ˈmælmoʊ"], context: "Malmo, Minnesota"),
            ],
            misspellings: [
                "'til": "till", "Haris": "Harris", known: "", "supercede": "supersede",
                "Malmo": "Malmö",
            ]
        )
        #expect(merged.misspellings.isEmpty)
        #expect(
            merged.entries.map(\.entry.spelling).sorted() == [
                "'til", "Haris", "Malmo", "Mary", "supercede",
            ])
    }
}
