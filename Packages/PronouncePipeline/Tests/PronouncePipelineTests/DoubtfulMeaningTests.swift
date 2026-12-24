import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of a meaning whose every pronunciation is in doubt, and of the entries that no card shows
/// beside one that lost a pronunciation (REQ-REV-15, D-455).
internal struct DoubtfulMeaningTests {
    /// The word *qasr* as two lists have it, both wrong.
    ///
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func qasr() throws -> Entry {
        try SpellingReviewFixture.entry(
            "qasr", .word, [("ˈkeɪsɚ", ["cmudict"]), ("ˈkjusɚ", ["moby"])])
    }

    /// What the first reviewer's doubts and the second reviewer's answers make of *qasr*.
    ///
    /// - Parameters:
    ///   - third: What a third reviewer says of the second's own pronunciation.
    ///   - heard: What the second reviewer finds right of each sound, and the reviewer's own.
    /// - Returns: The outcome.
    /// - Throws: An error for an answer that fails.
    private static func settle(
        third: LookVerdict, hearing heard: [String: (right: [String], own: String?)]
    ) throws -> ReviewOutcome {
        let entry = try qasr()
        return SpellingReviewFixture.apply(
            [entry],
            answers: [try SpellingReviewFixture.doubt(["ˈkeɪsɚ", "ˈkjusɚ"], of: [entry])],
            hearing: { heard[$0.doubted] ?? ([], nil) },
            third: third)
    }

    @Test
    internal func `REQ-REV-15 the first of all wrong sounds gives way to the right one`() throws {
        let own = [
            "ˈkeɪsɚ": (right: [String](), own: String?("ˈkɑsɚ")),
            "ˈkjusɚ": (right: [], own: "ˈkɑsɚ"),
        ]
        let agreed = try Self.settle(third: .agreed, hearing: own)
        #expect(SpellingReviewFixture.sounds(agreed) == [["ˈkɑsɚ"]])
        #expect(agreed.measure.doubtful.map(\.fate) == [.changed, .changed])
        #expect(agreed.counts.impossible == 0)
        // Until a third reviewer agrees, the first sound stays; the other goes.
        let waiting = try Self.settle(third: .notAsked, hearing: own)
        #expect(SpellingReviewFixture.sounds(waiting) == [["ˈkeɪsɚ"]])
        #expect(waiting.proposals.count == 1)
        #expect(Set(waiting.measure.doubtful.map(\.fate)) == [.waiting, .changed])
        let refused = try Self.settle(third: .refused, hearing: own)
        #expect(SpellingReviewFixture.sounds(refused) == [["ˈkeɪsɚ"]])
        #expect(Set(refused.measure.doubtful.map(\.fate)) == [.unsettled, .changed])
    }

    @Test
    internal func `REQ-REV-15 without a right sound the first of all wrong ones stays`() throws {
        let none = [
            "ˈkeɪsɚ": (right: [String](), own: String?.none), "ˈkjusɚ": (right: [], own: nil),
        ]
        let outcome = try Self.settle(third: .agreed, hearing: none)
        #expect(SpellingReviewFixture.sounds(outcome) == [["ˈkeɪsɚ"]])
        // The second reviewer's own is no other sound when it is the first one again.
        let same = [
            "ˈkeɪsɚ": (right: [String](), own: String?.none),
            "ˈkjusɚ": (right: [], own: "ˈkeɪsɚ"),
        ]
        let kept = try Self.settle(third: .agreed, hearing: same)
        #expect(SpellingReviewFixture.sounds(kept) == [["ˈkeɪsɚ"]] && kept.proposals.isEmpty)
    }

    @Test
    internal func `REQ-REV-15 answers that contradict each other change nothing`() throws {
        // Asked about each sound alone, the second reviewer calls the other one right each time.
        let outcome = try Self.settle(
            third: .agreed,
            hearing: [
                "ˈkeɪsɚ": (right: ["ˈkjusɚ"], own: nil), "ˈkjusɚ": (right: ["ˈkeɪsɚ"], own: nil),
            ])
        #expect(outcome.entries == [try Self.qasr()])
        #expect(outcome.measure.doubtful.map(\.fate) == [.unsettled, .unsettled])
        #expect(outcome.counts.made.isEmpty && outcome.counts.impossible == 0)
    }

    @Test
    internal func `REQ-REV-14 a change that could not be made is not called one`() throws {
        // Said the same, the two uses would be one to a reader (REQ-ENT-2).
        let entries = [
            try SpellingReviewFixture.use(
                "bass", [("bæs", ["moby"])], detail: nil, sense: [.noun]),
            try SpellingReviewFixture.use(
                "bass", [("beɪs", ["moby"])], detail: nil, sense: [.noun]),
        ]
        let outcome = SpellingReviewFixture.apply(
            entries,
            answers: [try SpellingReviewFixture.doubt(["bæs"], of: entries)],
            hearing: { _ in (["beɪs"], nil) },
            third: .notAsked)
        #expect(outcome.entries == entries)
        #expect(outcome.counts.impossible == 1 && outcome.counts.made.isEmpty)
        #expect(outcome.measure.doubtful.map(\.fate) == [.unsettled])
    }

    @Test
    internal func `REQ-REV-15 a wrong sound goes from the entry that no card shows too`() throws {
        // The card of *vs* takes in *v.s.*, which says nothing more (REQ-UI-9).
        let entries = [
            try SpellingReviewFixture.entry(
                "vs", .word, [("ˌviˈɛs", ["moby"]), ("ˈvɝsəs", ["wiktionary"])]),
            try SpellingReviewFixture.entry("v.s.", .word, [("ˌviˈɛs", ["moby"])]),
            try SpellingReviewFixture.entry(
                "v-s", .word, [("ˌviˈɛs", ["moby"]), ("vɪs", ["moby"])]),
        ]
        let spelling = SpellingReviewFixture.spelling(entries)
        #expect(spelling.hidden.first == spelling.group.places[1])
        let answer = try SpellingReviewFixture.doubt(["ˌviˈɛs"], of: entries)
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [answer], hearing: { _ in (["ˈvɝsəs"], nil) }, third: .notAsked)
        #expect(SpellingReviewFixture.sounds(outcome) == [["ˈvɝsəs"], ["ˈvɝsəs"], ["vɪs"]])
        #expect(outcome.entries[1].pronunciations[0].sources.map(\.rawValue) == ["wiktionary"])
        // Found right, it stays in both.
        let right = SpellingReviewFixture.apply(
            entries, answers: [answer], hearing: { ($0.sounds, nil) }, third: .notAsked)
        #expect(right.entries == entries)
    }

    @Test
    internal func `REQ-REV-15 a hidden entry of another kind keeps its sounds`() throws {
        let entries = [
            try SpellingReviewFixture.entry("Dr", .word, [("dɹaɪv", ["moby"])]),
            try SpellingReviewFixture.entry("Dr", .title, [("dɹaɪv", ["wikipedia"])]),
            try SpellingReviewFixture.entry("Dr.", .title, [("dɹaɪv", ["wikipedia"])]),
            try SpellingReviewFixture.entry("Dr", .name, [("ˈdɑktɚ", ["wiktionary"])]),
        ]
        let spelling = SpellingReviewFixture.spelling(entries)
        #expect(spelling.hidden == [spelling.group.places[2]])
        // The reviewers find the sound wrong for the word, and right for the film.
        let answer = try SpellingReviewFixture.doubt(["dɹaɪv"], of: entries)
        let outcome = SpellingReviewFixture.apply(
            entries,
            answers: [answer],
            hearing: { ($0.about.hasPrefix("Word") ? ["ˈdɑktɚ"] : ["dɹaɪv"], nil) },
            third: .notAsked)
        #expect(
            SpellingReviewFixture.sounds(outcome) == [
                ["ˈdɑktɚ"], ["dɹaɪv"], ["dɹaɪv"], ["ˈdɑktɚ"],
            ])
    }

    @Test
    internal func `REQ-REV-15 a replaced sound is replaced in the hidden entry too`() throws {
        let entries = [
            try SpellingReviewFixture.entry("Dr", .word, [("dɹaɪv", ["moby"])]),
            try SpellingReviewFixture.entry("Dr.", .word, [("dɹaɪv", ["moby"])]),
            try SpellingReviewFixture.entry(
                "Dr", .title, [("ˈdɑktɚ", ["wikipedia"])], context: "Dr (film)", detail: nil),
        ]
        let spelling = SpellingReviewFixture.spelling(entries)
        #expect(spelling.hidden == [spelling.group.places[1]])
        let answer = try SpellingReviewFixture.doubt(["dɹaɪv"], of: entries)
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [answer], hearing: { _ in (["ˈdɑktɚ"], nil) }, third: .notAsked)
        #expect(SpellingReviewFixture.sounds(outcome) == [["ˈdɑktɚ"], ["ˈdɑktɚ"], ["ˈdɑktɚ"]])
        #expect(outcome.counts.made == ["wrong pronunciations replaced": 1])
    }
}
