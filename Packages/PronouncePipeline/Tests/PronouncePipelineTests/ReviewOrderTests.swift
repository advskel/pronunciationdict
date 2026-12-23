import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of when an answer's order asks for a change (REQ-REV-10, REQ-REV-12).
internal struct ReviewOrderTests {
    /// The surname *Frey* and two people of that name, said the same.
    ///
    /// - Returns: The entries, in `sort` order.
    /// - Throws: `EntryError`.
    private static func frey() throws -> [Entry] {
        try ["", "Casey Frey", "Glenn Frey"].map { person in
            try SpellingReviewFixture.entry(
                "Frey",
                person.isEmpty ? .name : .person,
                [("fɹaɪ", ["wikipedia"])],
                context: person,
                detail: nil)
        }
    }

    /// The entries once two reviewers agree on what comes first.
    ///
    /// - Parameter contexts: The contexts of the meanings the answer names, in its order.
    /// - Returns: What the review did.
    /// - Throws: An error for an answer that fails.
    private static func outcome(naming contexts: [String]) throws -> ReviewOutcome {
        let entries = try frey()
        let question = SpellingReviewFixture.spelling(entries).question
        let numbers = contexts.compactMap { context in
            question.meanings.firstIndex { $0.context == context }.map { $0 + 1 }
        }
        let answer = try #require(
            try SpellingReviewFixture.kept(#""order": \#(numbers)"#, for: question))
        return SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
    }

    @Test
    internal func `REQ-REV-12 what an answer does not name may not stand among what it names`()
        throws
    {
        // The two it names stand in its order already, but with Casey Frey between them.
        let outcome = try Self.outcome(naming: ["", "Glenn Frey"])
        #expect(outcome.entries.map(\.context) == ["", "Glenn Frey", "Casey Frey"])
        #expect(outcome.counts.made == ["orders": 1])
    }

    @Test
    internal func `REQ-REV-10 an order that holds already asks for no change`() throws {
        for contexts in [[""], ["", "Casey Frey"], ["", "Casey Frey", "Glenn Frey"]] {
            let outcome = try Self.outcome(naming: contexts)
            #expect(outcome.entries == (try Self.frey()))
            #expect(outcome.counts.made.isEmpty)
        }
    }
}
