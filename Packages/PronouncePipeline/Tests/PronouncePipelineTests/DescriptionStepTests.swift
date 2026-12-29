import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what an accepted answer about a description does to its entry (REQ-REV-10,
/// REQ-REV-12, D-444).
internal struct DescriptionStepTests {
    /// What the step made of one entry.
    private struct Done {
        /// The entry's description.
        let detail: String?

        /// Whether it still has the AI's mark.
        let isFromAI: Bool

        /// What the step counted.
        let outcome: DescriptionOutcome
    }

    /// An accepted answer about Arlberg.
    ///
    /// - Parameters:
    ///   - judgment: What it says.
    ///   - description: The description it is about.
    ///   - correction: The right description, if any.
    ///   - spelling: The spelling it is about.
    /// - Returns: The answer.
    private static func answer(
        _ judgment: DescriptionJudgment,
        about description: String = "Pass in Austria",
        to correction: String? = nil,
        spelled spelling: String = "Arlberg"
    ) -> DescriptionAnswer {
        DescriptionAnswer(
            spelling: spelling,
            kind: "place",
            context: "",
            description: description,
            judgment: judgment,
            correction: correction,
            link: judgment == .open ? nil : "https://en.wikipedia.org/wiki/Arlberg",
            said: correction == nil ? nil : "Wikipedia, Arlberg: a massif",
            round: nil
        )
    }

    /// Applies answers to the entry of Arlberg, described as "Pass in Austria" by the AI.
    ///
    /// - Parameters:
    ///   - contexts: The answers from the evidence.
    ///   - searches: The answers from a search.
    ///   - looks: What the second reviewers said.
    ///   - kind: The entry's kind.
    /// - Returns: What the step made of it.
    /// - Throws: An error if the step fails.
    private static func apply(
        _ contexts: [DescriptionAnswer],
        searches: [DescriptionAnswer] = [],
        looks: LookAnswers = .empty,
        kind: EntryKind = .place
    ) throws -> Done {
        var entries = [try EvidenceFixture.entry("Arlberg", kind, "Pass in Austria")]
        let step = DescriptionStep(
            answers: DescriptionAnswers(contexts: contexts, searches: searches),
            looks: looks,
            popularity: ["arlberg": 40]
        )
        let outcome = try step.apply(to: &entries)
        return Done(
            detail: entries[0].detail, isFromAI: entries[0].isDetailFromAI, outcome: outcome)
    }

    @Test
    internal func `REQ-REV-12 a confirmed description loses its mark`() throws {
        let done = try Self.apply([Self.answer(.confirmed)])
        #expect(done.detail == "Pass in Austria" && !done.isFromAI)
        #expect(done.outcome == DescriptionOutcome(confirmed: 1))
    }

    @Test
    internal func `REQ-REV-12 a description that changed since is not confirmed`() throws {
        let done = try Self.apply([Self.answer(.confirmed, about: "Pass in austria")])
        #expect(done.isFromAI)
        #expect(done.outcome.unasked == 1 && done.outcome.stale == 1)
    }

    @Test
    internal func `D-455 a confirmed description outlasts a change of the spelling's capitals`()
        throws
    {
        let done = try Self.apply([Self.answer(.confirmed, spelled: "arlberg")])
        #expect(!done.isFromAI && done.outcome == DescriptionOutcome(confirmed: 1))
        let other = try Self.apply([Self.answer(.confirmed, spelled: "Ahrlberg")])
        #expect(other.isFromAI && other.outcome.unasked == 1 && other.outcome.stale == 1)
    }

    @Test
    internal func `REQ-REV-8 an answer about cafe is found for the café of the dictionary (D-508)`()
    {
        let key = { (spelling: String) in
            DescriptionKey(
                spelling: spelling, kind: "word", context: "", description: "Small eatery")
        }
        let answer = { (spelling: String, judgment: DescriptionJudgment) in
            DescriptionAnswer(
                spelling: spelling,
                kind: "word",
                context: "",
                description: "Small eatery",
                judgment: judgment,
                correction: nil,
                link: nil,
                said: nil
            )
        }
        let answers = DescriptionAnswers(contexts: [answer("cafe", .open)], searches: [])
        #expect(answers.isLeftOpen(key("café")) && answers.isLeftOpen(key("cafe")))
        #expect(answers.answer(for: key("café"))?.answer.spelling == "cafe")
        // The answer about the very spelling comes first, and another description has none.
        let both = DescriptionAnswers(
            contexts: [answer("cafe", .open), answer("café", .confirmed)], searches: [])
        #expect(both.answer(for: key("café"))?.answer.spelling == "café")
        #expect(both.answer(for: key("cafes")) == nil)
    }

    @Test
    internal func `REQ-REV-10 a correction waits for the second reviewer`() throws {
        let answers = [Self.answer(.corrected, to: "Massif in Austria")]
        let waiting = try Self.apply(answers)
        #expect(waiting.detail == "Pass in Austria" && waiting.isFromAI)
        let proposal = try #require(waiting.outcome.proposals.first)
        #expect(proposal.today == "Pass in Austria" && proposal.proposed == "Massif in Austria")
        #expect(proposal.list == "contexts" && proposal.subject == "Arlberg")
        #expect(proposal.popularity == 40 && proposal.about.contains("a massif"))
        #expect(!proposal.about.contains("|"))
        let agreed = try Self.apply(answers, looks: LookAnswers(agreed: [proposal.identity: true]))
        #expect(agreed.detail == "Massif in Austria" && !agreed.isFromAI)
        #expect(agreed.outcome == DescriptionOutcome(corrected: 1))
        let refused = try Self.apply(
            answers, looks: LookAnswers(agreed: [proposal.identity: false]))
        #expect(refused.detail == "Pass in Austria" && refused.isFromAI)
        #expect(refused.outcome == DescriptionOutcome(refused: 1))
    }

    @Test
    internal func `REQ-REV-9 a search answers only what the evidence left open`() throws {
        let open = try Self.apply([Self.answer(.open)])
        #expect(open.isFromAI && open.outcome == DescriptionOutcome(open: 1))
        let searched = try Self.apply(
            [Self.answer(.open)], searches: [Self.answer(.confirmed)])
        #expect(!searched.isFromAI)
        let both = try Self.apply(
            [Self.answer(.confirmed)], searches: [Self.answer(.corrected, to: "Massif")])
        #expect(both.detail == "Pass in Austria" && !both.isFromAI)
        let nothing = try Self.apply([Self.answer(.open)], searches: [Self.answer(.open)])
        #expect(nothing.isFromAI && nothing.outcome.open == 1)
    }

    @Test
    internal func `D-406 nothing about a person is confirmed`() throws {
        let person = DescriptionAnswer(
            spelling: "Arlberg",
            kind: "person",
            context: "",
            description: "Pass in Austria",
            judgment: .confirmed,
            correction: nil,
            link: "https://en.wikipedia.org/wiki/Arlberg",
            said: nil,
            round: nil
        )
        let done = try Self.apply([person], kind: .person)
        #expect(done.isFromAI && done.outcome.confirmed == 0)
    }

    @Test
    internal func `REQ-REV-12 the merge applies the answers and the report counts them`() throws {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.descriptions = DescriptionAnswers(
            contexts: [Self.answer(.confirmed, about: "Not there")], searches: [])
        let merged = try merger.merge([try MergeFixture.word("misaki_gold", "cat", ["kæt"])])
        #expect(merged.descriptions.stale == 1 && merged.descriptions.unasked == 0)
        #expect(merged.descriptions.reportLine.contains("a description that is gone: 1"))
    }
}
