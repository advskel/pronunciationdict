import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what still counts of an answer whose line another spelling headed (REQ-REV-5, D-457).
internal struct EarlierAnswerTests {
    /// The words *today* and *to-day*, the second with what one source gives that spelling.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func today() throws -> [Entry] {
        [
            try SpellingReviewFixture.entry("today", .word, [("təˈdeɪ", ["cmudict"])]),
            try SpellingReviewFixture.entry("to-day", .word, [("ˈtu ˈdeɪ", ["moby"])]),
        ]
    }

    /// The words *old man* and *Oldman*, the first as one source says it, wrongly.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func oldMan() throws -> [Entry] {
        [
            try SpellingReviewFixture.entry("old man", .word, [("ˈoʊld ˈmɑn", ["moby"])]),
            try SpellingReviewFixture.entry("Oldman", .name, [("ˈoʊldmən", ["cmudict"])]),
        ]
    }

    /// Reviews two spellings of one search key, about which an answer was given under the first
    /// one's heading, and another under today's.
    ///
    /// - Parameters:
    ///   - entries: Their entries: the first spelled as the earlier line was headed.
    ///   - doubted: The sound that the earlier answer doubts.
    ///   - verdict: What the second reviewer said of it then: what is right, or the reviewer's own.
    ///   - third: What a third reviewer said of the second one's own then.
    ///   - later: Writes the later answer, by the places of the entries. Of a sound that it doubts
    ///     the second reviewer finds the others right.
    /// - Returns: The outcome.
    /// - Throws: An error where nobody was asked about the earlier doubt.
    private static func review(
        _ entries: [Entry],
        doubting doubted: String,
        verdict: (right: [String], own: String?),
        third: LookVerdict,
        later: (inout SpellingAnswer, [String]) -> Void
    ) throws -> ReviewOutcome {
        let spelling = SpellingReviewFixture.spelling(entries)
        let key = spelling.group.key
        var earlier = SpellingAnswer(key: key, fingerprint: spelling.group.fingerprint)
        earlier.doubts = [doubted]
        var answer = SpellingAnswer(key: key, fingerprint: spelling.question.fingerprint)
        let silent = [earlier, answer]
        let first = try #require(
            SpellingReviewFixture.apply(entries, answers: silent).soundLines.first
        ).question
        #expect([first.spelling, spelling.question.spelling] == [entries[0].spelling, key])
        var known = [
            SoundAnswer(
                identity: first.identity,
                spelling: first.spelling,
                right: verdict.right,
                own: verdict.own)
        ]
        let written = SpellingReviewFixture.apply(
            entries, answers: silent, looks: .empty, sounds: SoundAnswers(known), ordinary: [])
        let looks =
            third == .notAsked
            ? [:]
            : Dictionary(
                uniqueKeysWithValues: written.proposals.map { ($0.identity, third == .agreed) })
        later(&answer, spelling.group.places.map(String.init))
        for line in SpellingReviewFixture.apply(entries, answers: [answer]).soundLines {
            known.append(
                SoundAnswer(
                    identity: line.question.identity,
                    spelling: line.question.spelling,
                    right: line.question.sounds.filter { $0 != line.question.doubted },
                    own: nil))
        }
        return SpellingReviewFixture.apply(
            entries,
            answers: [earlier, answer],
            looks: LookAnswers(agreed: looks),
            sounds: SoundAnswers(known),
            ordinary: [])
    }

    @Test
    internal func `REQ-REV-5 what an earlier answer put right still counts, but not its order`()
        throws
    {
        let entries = try Self.today()
        let spelling = SpellingReviewFixture.spelling(entries)
        let places = spelling.group.places
        // The line headed "to-day" had the old spelling first, and told how it is said.
        var earlier = SpellingAnswer(key: "today", fingerprint: spelling.group.fingerprint)
        earlier.order = [places[1], places[0]]
        earlier.sounds = [String(places[1]): "təˈdeɪ"]
        var later = SpellingAnswer(key: "today", fingerprint: spelling.question.fingerprint)
        later.order = [places[0]]
        let answers = [earlier, later]
        let asked = SpellingReviewFixture.apply(entries, answers: answers).proposals
        #expect(asked.map(\.subject) == ["to-day"])
        let agreed = SpellingReviewFixture.apply(entries, answers: answers, agreeing: true)
        #expect(SpellingReviewFixture.sounds(agreed) == [["təˈdeɪ"], ["təˈdeɪ", "ˈtu ˈdeɪ"]])
        #expect(agreed.leading == ["today": "today"])
        let refused = SpellingReviewFixture.apply(entries, answers: answers, agreeing: false)
        #expect(refused.entries == entries)
        // Without an answer under today's heading, the spelling waits for one.
        let alone = SpellingReviewFixture.apply(entries, answers: [earlier], agreeing: true)
        #expect(alone.entries == entries && alone.orderLines.count == 1)
        // What the later one says of that sound itself stands.
        later.sounds = [String(places[1]): "ˈtu ˈdeɪ"]
        let newer = SpellingReviewFixture.apply(entries, answers: [earlier, later], agreeing: true)
        #expect(newer.entries == entries)
    }

    @Test
    internal func `REQ-REV-5 a sound that an earlier answer doubted is still in doubt`() throws {
        let entries = try Self.today()
        let spelling = SpellingReviewFixture.spelling(entries)
        var earlier = SpellingAnswer(key: "today", fingerprint: spelling.group.fingerprint)
        earlier.doubts = ["ˈtu ˈdeɪ"]
        var later = SpellingAnswer(key: "today", fingerprint: spelling.question.fingerprint)
        let asked = SpellingReviewFixture.apply(entries, answers: [earlier, later]).soundLines
        #expect(asked.map(\.question.doubted) == ["ˈtu ˈdeɪ"])
        #expect(asked.map(\.question.spelling) == ["to-day"])
        later.doubts = ["ˈtu ˈdeɪ"]
        let again = SpellingReviewFixture.apply(entries, answers: [earlier, later]).soundLines
        #expect(again.map(\.question.spelling) == ["today"])
    }

    @Test
    internal func `D-457 an earlier answer counts only where the later one is silent`() {
        let fix = { (meaning: Int, isGone: Bool) in
            var fix = ReviewFix(of: meaning)
            fix.isGone = isGone
            fix.kind = isGone ? nil : "word"
            return fix
        }
        let addition = { (kind: String) in
            ReviewAddition(kind: kind, detail: "a thing", series: nil, ipa: "ə")
        }
        var earlier = SpellingAnswer(key: "a", fingerprint: "1")
        earlier.order = [2, 1]
        earlier.ipa = "eɪ"
        earlier.sounds = ["1": "ʌ", "2": "æ", "3": "ɑ", "4": "ə"]
        earlier.doubts = ["æ", "ɔ", "ɛ"]
        earlier.fixes = [fix(3, false), fix(4, false), fix(5, true), fix(6, true)]
        earlier.additions = [addition("brand"), addition("place")]
        earlier.uses = ["1": "one", "2": "two", "3": "three"]
        // Nothing but the order and the reviewer's own sound is left out beside a silent one.
        var whole = earlier
        whole.order = []
        whole.ipa = nil
        #expect(earlier.rest(after: SpellingAnswer(key: "a", fingerprint: "2")) == whole)
        var later = SpellingAnswer(key: "a", fingerprint: "2")
        later.order = [5]
        later.sounds = ["1": "ɔ"]
        later.doubts = ["æ"]
        later.fixes = [fix(3, true)]
        later.additions = [addition("brand")]
        later.uses = ["1": "another"]
        var rest = SpellingAnswer(key: "a", fingerprint: "1")
        rest.sounds = ["4": "ə"]
        rest.doubts = ["ɛ"]
        rest.fixes = [fix(4, false), fix(6, true)]
        rest.additions = [addition("place")]
        rest.uses = ["2": "two"]
        #expect(earlier.rest(after: later) == rest)
    }

    @Test
    internal func `REQ-REV-5 a sound replaced under the meaning's own spelling stays so`() throws {
        let laters: [(inout SpellingAnswer, [String]) -> Void] = [
            // The line headed "oldman" doubts the sound too, and there the surname's was chosen.
            { answer, _ in answer.doubts = ["ˈoʊld ˈmɑn"] },
            // Or it finds the wrong sound the best of those it lists, or the surname's.
            { answer, places in answer.sounds = [places[0]: "ˈoʊld ˈmɑn"] },
            { answer, places in answer.sounds = [places[0]: "ˈoʊldmən"] },
        ]
        for later in laters {
            let outcome = try Self.review(
                try Self.oldMan(),
                doubting: "ˈoʊld ˈmɑn",
                verdict: ([], "ˌoʊld ˈmæn"),
                third: .agreed,
                later: later)
            #expect(SpellingReviewFixture.sounds(outcome) == [["ˌoʊld ˈmæn"], ["ˈoʊldmən"]])
            // It is changed once, and nothing else is tried or asked.
            #expect(outcome.measure.doubtful.map(\.fate) == [.changed])
            #expect(outcome.counts.impossible == 0 && outcome.proposals.isEmpty)
        }
    }

    @Test
    internal func `REQ-REV-5 today's line tells how the other meanings are said`() throws {
        // Under "re-sign" both reviewers took *resign* for signing again.
        let resign = [
            try SpellingReviewFixture.entry("re-sign", .word, [("ɹiˈsaɪn", ["wiktionary"])]),
            try SpellingReviewFixture.entry("resign", .word, [("ɹɪˈzaɪn", ["cmudict"])]),
        ]
        let outcome = try Self.review(
            resign, doubting: "ɹɪˈzaɪn", verdict: (["ɹiˈsaɪn"], nil), third: .notAsked
        ) { answer, places in
            answer.sounds = [places[1]: "ɹɪˈzaɪn"]
        }
        #expect(SpellingReviewFixture.sounds(outcome) == [["ɹiˈsaɪn"], ["ɹɪˈzaɪn"]])
    }

    @Test
    internal func `REQ-REV-5 what no two reviewers replaced then today's line settles`() throws {
        // The second reviewer found ours right, wrote another that a third refused, or one that
        // nobody was asked about, which nobody is asked about now.
        let ours = (right: ["ˈoʊld ˈmɑn"], own: String?.none)
        let another = (right: [String](), own: String?.some("ˌoʊld ˈmæn"))
        for (verdict, third) in [
            (ours, LookVerdict.notAsked), (another, .refused), (another, .notAsked),
        ] {
            let outcome = try Self.review(
                try Self.oldMan(), doubting: "ˈoʊld ˈmɑn", verdict: verdict, third: third
            ) { answer, _ in
                answer.doubts = ["ˈoʊld ˈmɑn"]
            }
            #expect(SpellingReviewFixture.sounds(outcome) == [["ˈoʊldmən"], ["ˈoʊldmən"]])
            #expect(outcome.proposals.isEmpty && outcome.soundLines.isEmpty)
            #expect(outcome.counts.refused == 0)
        }
    }
}
