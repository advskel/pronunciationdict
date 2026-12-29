import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of how the review joins the names from around the world (REQ-REV-17, D-470,
/// R8-24).
internal struct ReviewStepEdgeTests {
    /// The surname *Mora*, with a person who has it and a place.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func mora() throws -> [Entry] {
        [
            try SpellingReviewFixture.entry(
                "Mora", .person, [("ˈmɔɹə", ["wikipedia"])], context: "José Mora", detail: nil),
            try SpellingReviewFixture.entry(
                "Mora", .place, [("ˈmɔɹə", ["generated"])], context: "", detail: "Town in Spain"),
        ]
    }

    /// The review of entries, every proposed change agreed with.
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - answers: The accepted answers.
    ///   - world: The spellings that `world-names` answers.
    /// - Returns: The outcome.
    private static func apply(
        _ entries: [Entry], _ answers: [SpellingAnswer], world: [String]
    ) -> ReviewOutcome {
        var judged: [String: Bool] = [:]
        while true {
            var inputs = ReviewInputs(
                answers: SpellingAnswers(answers, seen: []),
                looks: LookAnswers(agreed: judged),
                definitions: .empty)
            inputs.worldNames = AddedNames(spellings: world)
            let outcome = ReviewStep(
                inputs: inputs,
                popularity: [:],
                facts: ReviewFacts(
                    names: MergeFixture.names,
                    wordRanks: [:],
                    placePopulations: [:],
                    evaluation: []),
                ordinaryWords: [],
                phraseWords: PhraseWords(entries)
            )
            .apply(to: entries)
            guard !outcome.proposals.isEmpty else {
                return outcome
            }
            for proposal in outcome.proposals {
                judged[proposal.identity] = true
            }
        }
    }

    @Test
    internal func `REQ-REV-17 a name that the review made of another meaning is not added twice`()
        throws
    {
        let adding = try SpellingReviewFixture.accepted(to: try Self.mora()) { _ in
            #""add": [{"kind": "name", "detail": "surname", "ipa": "ˈmɔɹə"}]"#
        }
        let world = try SpellingReviewFixture.entry(
            "Mora", .name, [("ˈmɔɹə", ["generated"])], context: "", detail: nil)
        let outcome = Self.apply(try Self.mora() + [world], [adding], world: ["Mora"])
        #expect(outcome.entries.filter { $0.kind == .name }.count == 1)
        #expect(outcome.entries.map(\.kind).count == 3)
        #expect(outcome.counts.namesKnown == 1)
    }

    @Test(arguments: [("moby", true), ("generated", false)])
    internal func `REQ-REV-17 a word of a longer name stays beside a new name if a source says it`(
        source: String, stays: Bool
    ) throws {
        // D-521: the *miny* of "eeny, meeny, miny, moe" and the name *Miny*.
        let detail = PipelineConstants.innerWordDetail + "eeny, meeny, miny, moe"
        let inner = try SpellingReviewFixture.entry(
            "miny", .word, [("ˈmaɪni", [source])], context: "", detail: detail)
        let world = try SpellingReviewFixture.entry("Miny", .name, [("ˈmɪni", ["generated"])])
        let question = SpellingReviewFixture.spelling([inner]).question
        let seen = SpellingAnswer(key: "miny", fingerprint: question.fingerprint)
        let outcome = Self.apply([world, inner], [seen], world: ["Miny"])
        #expect(outcome.entries == (stays ? [inner, world] : [world]))
        // The question about the two is asked without it, so that an accepted answer still holds.
        #expect(outcome.orderLines.isEmpty)
        #expect(outcome.counts.namesKnown == 0)
    }

    @Test
    internal func `REQ-REV-12 an order that an answer finds right holds though the cards changed`()
        throws
    {
        let word = try SpellingReviewFixture.entry("don't", .word, [("doʊnt", ["cmudict"])])
        let name = try SpellingReviewFixture.entry("Dont", .name, [("dɑnt", ["generated"])])
        let entries = [word, name]
        // D-521: the cards that the answers were asked about begin with the rare name.
        let spelling = SpellingReviewFixture.spelling(entries)
        #expect(spelling.question.meanings.map(\.kind) == ["name", "word"])
        let ordered = { (order: [Int]) in
            var answer = SpellingAnswer(
                key: spelling.group.key, fingerprint: spelling.question.fingerprint)
            answer.order = order
            return answer
        }
        let places = spelling.question.meanings.map(\.place)
        #expect(spelling.confirmedOrder(by: ordered(places)) == .order(places))
        #expect(spelling.confirmedOrder(by: ordered([places[0]])) == .order([places[0]]))
        // Another order is a change, which a second reviewer sees, and none says nothing.
        #expect(spelling.confirmedOrder(by: ordered(places.reversed())) == nil)
        #expect(spelling.confirmedOrder(by: ordered([])) == nil)
        let outcome = SpellingReviewFixture.apply(entries, answers: [ordered(places)])
        #expect(outcome.proposals.isEmpty)
        #expect(outcome.entries.map(\.spelling) == ["Dont", "don't"])
        // A name that a source gives comes first by itself.
        let sourced = try SpellingReviewFixture.entry("Dont", .name, [("dɑnt", ["cmudict"])])
        let known = SpellingReviewFixture.spelling([word, sourced])
        #expect(known.confirmedOrder(by: ordered(known.question.meanings.map(\.place))) == nil)
    }
}
