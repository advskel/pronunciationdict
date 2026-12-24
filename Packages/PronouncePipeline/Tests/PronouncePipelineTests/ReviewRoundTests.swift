import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the question asked once more, about what the first answer changed (REQ-REV-12,
/// REQ-REV-13, D-455, D-458).
internal struct ReviewRoundTests {
    /// The surname *Mora*, with a person who has it.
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

    /// The first answer about *Mora*, which adds the name.
    ///
    /// - Parameter more: What else the answer says, after a comma.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    private static func adding(_ more: String = "") throws -> SpellingAnswer {
        try SpellingReviewFixture.accepted(to: try mora()) { _ in
            #""add": [{"kind": "name", "detail": "surname", "ipa": "ˈmɔɹə"}]"# + more
        }
    }

    /// Both cards of a word with two past forms, which say the same (*skied*).
    ///
    /// - Parameter details: The description of each.
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func skied(_ details: [String?]) throws -> [Entry] {
        [
            try SpellingReviewFixture.use(
                "skied", [("skid", ["cmudict"])], detail: details[0], sense: [.verb, .past]),
            try SpellingReviewFixture.use(
                "skied", [("skaɪd", ["wiktionary"])], detail: details[1], sense: [.verb, .past]),
        ]
    }

    /// The answer to a question that an outcome lists.
    ///
    /// - Parameters:
    ///   - outcome: The outcome, with one line of `order`.
    ///   - json: What gives the answer, without its number, from the line.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails, or when no line is listed.
    private static func answer(
        to outcome: ReviewOutcome, _ json: (OrderQuestion) throws -> String
    ) throws -> SpellingAnswer {
        let question = try #require(outcome.orderLines.first).question
        return try #require(try SpellingReviewFixture.kept(try json(question), for: question))
    }

    @Test
    internal func `D-458 a spelling with a meaning added is asked about once more`() throws {
        let entries = try Self.mora()
        let first = try Self.adding()
        let added = SpellingReviewFixture.apply(entries, answers: [first], agreeing: true)
        #expect(added.orderLines.map(\.question.meanings.count) == [3])
        #expect(added.counts.covered == 1 && added.counts.stale == 0)
        // The second answer orders what there is now; what it adds is left out.
        let second = try Self.answer(to: added) { question in
            let numbers = try [EntryKind.place, .name].map { kind in
                String(try SpellingReviewFixture.number(of: kind, in: question))
            }
            return #""order": [\#(numbers.joined(separator: ", "))], "#
                + #""add": [{"kind": "brand", "detail": "Shoes", "ipa": "ˈmɔɹə"}]"#
        }
        let ordered = SpellingReviewFixture.apply(
            entries, answers: [first, second], agreeing: true)
        #expect(ordered.entries.map(\.kind) == [.place, .name, .person])
        #expect(ordered.orderLines.isEmpty && ordered.proposals.isEmpty)
        #expect(ordered.leading == ["mora": "Mora"])
        // Turned down, it leaves what the first answer made, and is not asked again.
        let refused = SpellingReviewFixture.apply(
            entries, answers: [first, second], ordinary: []
        ) { $0.proposed.hasPrefix("this is missing") ? .agreed : .refused }
        #expect(refused.entries == added.entries && refused.orderLines.isEmpty)
    }

    @Test
    internal func `D-458 nothing is asked once more while a change waits`() throws {
        let entries = try Self.mora()
        let place = try SpellingReviewFixture.number(
            of: .place, in: SpellingReviewFixture.spelling(entries).question)
        let first = try Self.adding(#", "fix": [{"m": \#(place), "kind": "brand"}]"#)
        let agreeing = { (change: ReviewProposal) in
            change.proposed.hasPrefix("this is missing") ? LookVerdict.agreed : .notAsked
        }
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [first], ordinary: [], judging: agreeing)
        #expect(outcome.entries.count == 3 && outcome.counts.waiting == 1)
        #expect(outcome.orderLines.isEmpty)
    }

    @Test
    internal func `D-458 the second answer does not doubt what the first did`() throws {
        var entries = try Self.mora()
        entries[0] = try SpellingReviewFixture.entry(
            "Mora",
            .person,
            [("ˈmɔɹə", ["wikipedia"]), ("ˈmɑɹə", ["moby"])],
            context: "José Mora",
            detail: nil)
        let json = { (question: OrderQuestion) in
            #""doubt": ["\#(try SpellingReviewFixture.letter(of: "ˈmɑɹə", in: question))"]"#
        }
        var first = try SpellingReviewFixture.accepted(to: entries, json)
        first.additions = try Self.adding().additions
        let known = SoundAnswers(
            SpellingReviewFixture.apply(entries, answers: [first]).soundLines.map { line in
                SoundAnswer(
                    identity: line.question.identity,
                    spelling: "Mora",
                    right: line.question.sounds,
                    own: nil)
            })
        let added = SpellingReviewFixture.apply(entries, answers: [first], sounds: known)
        let second = try Self.answer(to: added, json)
        #expect(second.doubts == ["ˈmɑɹə"])
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [first, second], sounds: known)
        #expect(outcome.soundLines.isEmpty && outcome.measure.doubtful.map(\.fate) == [.right])
    }

    @Test
    internal func `REQ-REV-13 a use without words is asked about once more`() throws {
        let entries = try Self.skied([nil, nil])
        let silent = try SpellingReviewFixture.accepted(to: entries) { _ in #""order": []"# }
        let asked = SpellingReviewFixture.apply(entries, answers: [silent])
        let again = try #require(asked.orderLines.first).question
        // The same entries, but another question, so that the first answer does not cover it.
        #expect(again.fingerprint != silent.fingerprint && again.spelling == "skied")
        let told = try Self.answer(to: asked) { question in
            let uses = question.meanings.indices.map { index in
                let sound = question.sounds[question.meanings[index].sounds[0]]
                return #""\#(index + 1)": "\#(sound == "skid" ? "went on skis" : "hit high")""#
            }
            return #""use": {\#(uses.joined(separator: ", "))}"#
        }
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [silent, told], agreeing: true)
        #expect(outcome.entries.map(\.detail) == ["went on skis", "hit high"])
        #expect(outcome.orderLines.isEmpty)
    }

    @Test
    internal func `REQ-REV-13 which uses need words`() throws {
        let use = { (sense: [PronunciationTag], detail: String?) in
            try SpellingReviewFixture.use(
                "wound", [("wund", ["cmudict"])], detail: detail, sense: sense)
        }
        let hasUntold = { (entries: [Entry]) in
            ReviewGroup(key: "wound", entries: entries).hasUntoldUse
        }
        #expect(hasUntold(try Self.skied([nil, nil])))
        #expect(hasUntold(try Self.skied(["went on skis", nil])))
        #expect(!hasUntold(try Self.skied(["went on skis", "hit high"])))
        // A past form that no other use is says enough: *wound*, an injury and "past tense".
        #expect(!hasUntold([try use([.noun, .verb], "injury"), try use([.verb, .past], nil)]))
        #expect(hasUntold([try use([.noun, .verb], nil), try use([.verb, .past], nil)]))
        // One that is an adjective too says more than its name.
        #expect(
            hasUntold([try use([.noun], "injury"), try use([.verb, .past, .adjective], nil)]))
        // A word that is not split has no uses to tell apart.
        #expect(!hasUntold([try use([.noun], nil)]))
        #expect(!hasUntold(try SpellingReviewFixture.koch()))
    }
}
