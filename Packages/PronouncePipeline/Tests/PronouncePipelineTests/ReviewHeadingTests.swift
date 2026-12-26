import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the spelling that heads a line of the review, and of what a suggestion shows from its
/// answer (REQ-REV-5, REQ-IDX-4, D-457).
internal struct ReviewHeadingTests {
    /// The words *re-sign* and *resign*, as the merge orders them.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func resign() throws -> [Entry] {
        [
            try SpellingReviewFixture.entry("re-sign", .word, [("ɹiˈsaɪn", ["wiktionary"])]),
            try SpellingReviewFixture.entry("resign", .word, [("ɹɪˈzaɪn", ["cmudict"])]),
        ]
    }

    /// The two uses of *resign*, and the *re-sign* that no card shows, since the first says it.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func hidden() throws -> [Entry] {
        let again = [("ɹiˈsaɪn", ["wiktionary"])]
        return [
            try SpellingReviewFixture.use(
                "resign", [("ɹɪˈzaɪn", ["cmudict"])], detail: "quit", sense: [.verb]),
            try SpellingReviewFixture.use("resign", again, detail: nil, sense: [.verb]),
            try SpellingReviewFixture.entry("re-sign", .word, again),
        ]
    }

    /// The question about some spellings of one search key.
    ///
    /// - Parameter spellings: The spellings.
    /// - Returns: The question.
    /// - Throws: `EntryError`.
    private static func question(_ spellings: [String]) throws -> OrderQuestion {
        let kinds: [EntryKind] = [.word, .name, .place]
        return SpellingReviewFixture.spelling(
            try zip(spellings, kinds).map { spelling, kind in
                try SpellingReviewFixture.entry(spelling, kind, [("ɑ", ["cmudict"])])
            }
        ).question
    }

    @Test
    internal func `REQ-REV-5 a line is headed by the word as it is typed`() throws {
        let headed = [
            (["re-sign", "resign"], "resign"), (["new man", "Newman"], "newman"),
            (["can't", "cant"], "cant"), (["all-day", "Allday"], "allday"),
            (["O'Brien", "Obrien"], "Obrien"), (["expose", "exposé"], "expose"),
            (["Koch", "koch"], "koch"), (["US", "us"], "us"), (["Beyoncé"], "Beyoncé"),
            // No spelling is the plain word, so there is nothing else to ask about.
            (["re-sign", "Re-Sign"], "re-sign"),
        ]
        for (spellings, heading) in headed {
            #expect(try Self.question(spellings).spelling == heading)
            #expect(try Self.question(spellings.reversed()).spelling == heading)
        }
    }

    @Test
    internal func `REQ-REV-5 D-498 a line lists a name where its answer found it (math)`() throws {
        let entries = try [
            SpellingReviewFixture.use(
                "math", [("mæθ", ["cmudict"])], detail: "the study of numbers", sense: [.noun]),
            SpellingReviewFixture.use(
                "math", [("mʌt", ["wiktionary"])], detail: "a mowing", sense: [.noun]),
            SpellingReviewFixture.entry(
                "Math", .name, [("mɑt", ["generated"]), ("mæθ", ["generated"])]),
        ]
        // The app shows the name on its own card, but the line was asked with it on the word's.
        #expect(SpellingReviewFixture.spelling(entries).cards.shown == [0, 2, 1])
    }

    @Test
    internal func `REQ-REV-5 a meaning that is spelled otherwise says so`() throws {
        let resign = SpellingReviewFixture.spelling(try Self.resign()).question
        #expect(Set(resign.meanings.map(\.spelling)) == ["re-sign", ""])
        // Newman stands without its spelling, which is the line's with a capital.
        let newman = try Self.question(["new man", "Newman"])
        #expect(Set(newman.meanings.map(\.spelling)) == ["new man", ""])
    }

    @Test
    internal func `REQ-REV-5 an answer about another heading is asked again`() throws {
        let entries = try Self.resign()
        let group = ReviewGroup(key: "resign", entries: entries)
        // An answer from before, about "re-sign", has the fingerprint of the entries alone.
        var answer = SpellingAnswer(key: "resign", fingerprint: group.fingerprint)
        answer.order = [1]
        let outcome = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
        #expect(outcome.counts.stale == 1 && outcome.counts.covered == 0)
        #expect(outcome.orderLines.map(\.subject) == ["resign"])
        // A line whose heading was right keeps its answer.
        let koch = try SpellingReviewFixture.koch()
        let question = SpellingReviewFixture.spelling(koch).question
        #expect(question.fingerprint == ReviewGroup(key: "koch", entries: koch).fingerprint)
    }

    @Test
    internal func `REQ-REV-5 an answer headed by what no card shows is asked again`() throws {
        let entries = try Self.hidden()
        let spelling = SpellingReviewFixture.spelling(entries)
        #expect(spelling.cards.shown == [0, 1] && spelling.question.spelling == "resign")
        // Its line was headed "re-sign", when a card showed that too.
        var answer = SpellingAnswer(key: "resign", fingerprint: spelling.group.fingerprint)
        answer.order = [spelling.group.places[2]]
        let outcome = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
        #expect(outcome.counts.stale == 1 && outcome.orderLines.count == 1)
    }

    @Test
    internal func `D-464 an order passes over a meaning that no card shows any more`() throws {
        let entries = try Self.hidden()
        let spelling = SpellingReviewFixture.spelling(entries)
        let places = spelling.group.places
        var answer = SpellingAnswer(key: "resign", fingerprint: spelling.question.fingerprint)
        answer.order = [places[2], places[0], places[1]]
        let same = SpellingReviewFixture.apply(entries, answers: [answer])
        #expect(same.proposals.isEmpty && same.leading == ["resign": "resign"])
        answer.order = [places[2], places[1], places[0]]
        let other = SpellingReviewFixture.apply(entries, answers: [answer])
        let proposal = try #require(other.proposals.first)
        #expect(Set([proposal.today, proposal.proposed]) == ["1, then 2", "2, then 1"])
        let agreed = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
        #expect(agreed.entries.map(\.detail) == [nil, "quit", nil])
    }

    @Test
    internal func `REQ-IDX-4 the review says whose spelling a suggestion shows`() throws {
        let entries = try Self.resign()
        let answer = { (isPlain: Bool) in
            try SpellingReviewFixture.accepted(to: entries) { question in
                let first = question.meanings.firstIndex { $0.spelling.isEmpty == isPlain }
                return #""order": [\#(try #require(first) + 1)]"#
            }
        }
        // Someone who types "resign" sees it first already, so nothing is asked.
        let plain = SpellingReviewFixture.apply(entries, answers: [try answer(true)])
        #expect(plain.leading == ["resign": "resign"] && plain.proposals.isEmpty)
        // That signing again comes first would be a change, which a second reviewer judges.
        let other = try answer(false)
        let agreed = SpellingReviewFixture.apply(entries, answers: [other], agreeing: true)
        #expect(agreed.leading == ["resign": "re-sign"])
        let refused = SpellingReviewFixture.apply(entries, answers: [other], agreeing: false)
        #expect(refused.leading.isEmpty && refused.entries == entries)
        // An answer that puts nothing first says nothing of the suggestion.
        var silent = other
        silent.order = []
        let kept = SpellingReviewFixture.apply(entries, answers: [silent], agreeing: true)
        #expect(kept.leading.isEmpty)
    }

    @Test
    internal func `REQ-IDX-4 a suggestion shows the first meaning's spelling, then the plainest`() {
        let shown = { (key: String, leading: String?, texts: [String]) -> String in
            let choice = DisplayText(key: key, leading: leading)
            return texts.dropFirst().reduce(texts[0]) { current, text in
                choice.isBetter(text, than: current, isName: false) ? text : current
            }
        }
        #expect(shown("newman", nil, ["new man", "Newman"]) == "new man")
        #expect(shown("newman", "Newman", ["new man", "Newman"]) == "Newman")
        #expect(shown("allday", "all-day", ["Allday", "all-day"]) == "all-day")
        #expect(shown("resign", "resign", ["re-sign", "resign"]) == "resign")
        // Even over the text that is the key itself.
        #expect(shown("allday", "all-day", ["allday", "all-day"]) == "all-day")
        // The word in small letters stays before a name with the same letters.
        #expect(shown("koch", "Koch", ["Koch", "koch"]) == "koch")
        // Of capitals that differ, the first meaning's: the agency, not the surname.
        #expect(shown("dea", "DEA", ["Dea", "DEA"]) == "DEA")
        #expect(shown("dea", nil, ["Dea", "DEA"]) == "Dea")
    }
}
