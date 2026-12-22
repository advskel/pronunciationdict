import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of which keys the category step asks about when they are not among the most popular
/// (REQ-CAT-3).
internal struct CategoryQuestionTests {
    /// Applies the step to one entry of each record, with no key among the most popular.
    ///
    /// - Parameters:
    ///   - records: The records, each with one pronunciation.
    ///   - evidence: What is known beyond the entries.
    ///   - wordRanks: The word frequency ranks.
    /// - Returns: The keys asked about, in order.
    /// - Throws: `PipelineError` when an entry breaks a rule.
    private static func askedWhenUnpopular(
        _ records: [SourcedRecord], evidence: CategoryEvidence, wordRanks: [String: Int]
    ) throws -> [String] {
        let drafts = try records.map { try MergeFixture.draft([$0]) }
        let step = CategoryStep(
            answers: .empty,
            evidence: evidence,
            names: MergeFixture.names,
            popularity: [:],
            popular: [],
            wordRanks: wordRanks
        )
        return try step.apply(to: drafts).questions.map(\.key)
    }

    @Test
    internal func `REQ-CAT-3 an unpopular key is asked only when its source does not decide`()
        throws
    {
        var evidence = CategoryEvidence()
        evidence.ordinaryWords = [ExactText("gazebo")]
        evidence.fictionAnswers = [ExactText("bilbo")]
        evidence.lists = [ExactText("humira"): ListCategory(kind: .medicine, detail: nil)]
        let asked = try Self.askedWhenUnpopular(
            [
                // Asked: a capital, a source without capitals, an AI answer no list decides, and
                // an AI name made for the list `fiction`.
                try MergeFixture.word("wiktionary", "Boston", ["ˈbɔstən"]),
                try MergeFixture.word("cmudict", "grabman", ["ˈɡɹæbmən"]),
                try MergeFixture.word("generated", "simp", ["sɪmp"]),
                try MergeFixture.name("generated", "Bilbo", ["ˈbɪlboʊ"]),
                // Not asked: a small-letter headword, a small-letter word of a source with
                // capitals, a drug's list, another AI name, a sourced name, and a place.
                try MergeFixture.word("cmudict", "gazebo", ["ɡəˈziboʊ"]),
                try MergeFixture.word("wiktionary", "lead", ["lid"]),
                try MergeFixture.word("generated", "Humira", ["hjuˈmɪɹə"]),
                try MergeFixture.name("generated", "Woldu", ["ˈwoʊldu"]),
                try MergeFixture.name("wiktionary", "Jordan", ["ˈdʒɔɹdən"]),
                try MergeFixture.specific(
                    "wikipedia", "Lima", .place, ["ˈlimə"], context: "Lima"),
            ],
            evidence: evidence,
            wordRanks: ["lead": 900]
        )
        #expect(asked == ["bilbo", "boston", "grabman", "simp"])
    }

    @Test
    internal func `P-CAT-1 a frequent word that is only a name is asked`() throws {
        // *Germany* and *areas* are surnames in the Census lists and nothing else to CMUdict.
        let asked = try Self.askedWhenUnpopular(
            [
                try MergeFixture.name("cmudict", "Germany", ["ˈdʒɝməni"]),
                try MergeFixture.name("cmudict", "Koch", ["kɑk"]),
                try MergeFixture.name("cmudict", "Kovac", ["ˈkoʊvæk"]),
            ],
            evidence: CategoryEvidence(),
            wordRanks: [
                "germany": 1_353, "koch": PipelineConstants.frequentWordsConsidered,
                "kovac": PipelineConstants.frequentWordsConsidered + 1,
            ]
        )
        #expect(asked == ["germany", "koch"])
    }
}
