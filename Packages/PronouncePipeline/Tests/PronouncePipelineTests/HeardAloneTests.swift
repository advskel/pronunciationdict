import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the first sound of a spelling with several meanings that is asked about by itself,
/// where only CMUdict gives it (REQ-REV-7, REQ-REV-15, D-456).
internal struct HeardAloneTests {
    /// The surname *Kosar*, which CMUdict guesses, and a place.
    ///
    /// - Parameter sources: The sources of the surname's first sound.
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func kosar(_ sources: [String] = ["cmudict"]) throws -> [Entry] {
        [
            try SpellingReviewFixture.entry(
                "Kosar", .name, [("ˈkoʊzɚ", sources)], context: "", detail: "surname"),
            try SpellingReviewFixture.entry(
                "Kosar",
                .place,
                [("ˈkoʊʃɑɹ", ["wikipedia"])],
                context: "Košarovce",
                detail: "Village in Slovakia"),
        ]
    }

    /// The accepted answer that finds nothing wrong with some entries.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    private static func silent(on entries: [Entry]) throws -> SpellingAnswer {
        try SpellingReviewFixture.accepted(to: entries) { _ in #""order": []"# }
    }

    /// The accepted answer to a line of `say`.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - ipa: What the reviewer says.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    private static func said(_ line: SayLine, _ ipa: String) throws -> SpellingAnswer {
        let answer = try SpellingReviewFixture.answer(#"{"n": 1, "ipa": "\#(ipa)"}"#)
        guard case .kept(let kept) = line.verdict(on: answer) else {
            throw ReviewAnswerError(reason: "not kept")
        }
        return kept
            ?? SpellingAnswer(
                key: SpellingKeys.searchKey(line.subject), fingerprint: line.fingerprint)
    }

    /// The surname *Mies*, a guess of CMUdict's.
    ///
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func surname() throws -> Entry {
        try SpellingReviewFixture.entry(
            "Mies", .name, [("maɪz", ["cmudict"])], context: "", detail: "surname")
    }

    /// Another entry of the surname's spelling.
    ///
    /// - Parameters:
    ///   - context: What it is.
    ///   - kind: Its kind.
    ///   - ipa: Its sound.
    ///   - sources: The sources of the sound.
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func mies(
        _ context: String, _ kind: EntryKind, _ ipa: String, _ sources: [String]
    ) throws -> Entry {
        try SpellingReviewFixture.entry(
            "Mies", kind, [(ipa, sources)], context: context, detail: nil)
    }

    @Test
    internal func `REQ-REV-7 a guessed first sound is asked about by itself, unseen`() throws {
        let entries = try Self.kosar()
        let silent = try Self.silent(on: entries)
        let asked = SpellingReviewFixture.apply(entries, answers: [silent])
        let line = try #require(asked.sayLines.first)
        #expect(asked.sayLines.count == 1 && asked.orderLines.isEmpty)
        #expect(line.line(number: 1) == "1 | Kosar | Name · surname")
        // The reviewer says it otherwise, a second one agrees, so the name's sound is replaced and
        // the place's stays.
        let heard = try Self.said(line, "ˈkoʊsɑɹ")
        let agreed = SpellingReviewFixture.apply(
            entries,
            answers: [silent, heard],
            hearing: { ([$0.proposed ?? ""], nil) },
            third: .notAsked
        )
        #expect(SpellingReviewFixture.sounds(agreed) == [["ˈkoʊsɑɹ"], ["ˈkoʊʃɑɹ"]])
        #expect(agreed.measure.doubtful.map(\.fate) == [.changed] && agreed.sayLines.isEmpty)
        // It is no spelling of its own in the counts.
        #expect(agreed.counts.covered == 1)
        // The second reviewer finds ours right, so nothing changes.
        let kept = SpellingReviewFixture.apply(
            entries, answers: [silent, heard], hearing: { ([$0.doubted], nil) }, third: .notAsked)
        #expect(kept.entries == entries && kept.measure.doubtful.map(\.fate) == [.right])
        // The same sound again says nothing.
        let same = SpellingReviewFixture.apply(
            entries, answers: [silent, try Self.said(line, "ˈkoʊzɚ")])
        #expect(same.entries == entries && same.soundLines.isEmpty && same.sayLines.isEmpty)
    }

    @Test
    internal func `REQ-REV-7 another meaning with the same guess is asked about too`() throws {
        let entries = [
            try Self.surname(),
            try Self.mies("Ludwig Mies van der Rohe", .person, "maɪz", ["cmudict"]),
            try Self.mies("Mies, Switzerland", .place, "maɪz", ["cmudict", "wikipedia"]),
            try Self.mies("Mies (furniture)", .brand, "ˈmiəs", ["cmudict"]),
        ]
        let silent = try Self.silent(on: entries)
        let line = try #require(
            SpellingReviewFixture.apply(entries, answers: [silent]).sayLines.first)
        let answers = [silent, try Self.said(line, "mis")]
        // Nothing is asked about the others before the first meaning's sound is settled.
        let first = SpellingReviewFixture.apply(entries, answers: answers)
        #expect(first.soundLines.map(\.question.about) == ["Name · surname"])
        // Then the person is: another source has the place's sound, and the brand's is another.
        var asked: [String] = []
        let changed = SpellingReviewFixture.apply(
            entries,
            answers: answers,
            hearing: { question in
                asked.append(question.about)
                return ([question.proposed ?? ""], nil)
            },
            third: .notAsked
        )
        #expect(asked == ["Name · surname", "Person · Ludwig Mies van der Rohe"])
        #expect(SpellingReviewFixture.sounds(changed) == [["mis"], ["mis"], ["maɪz"], ["ˈmiəs"]])
        #expect(changed.measure.doubtful.map(\.fate) == [.changed, .changed])
        // The second reviewer finds ours right for the person, which keeps it.
        let kept = SpellingReviewFixture.apply(
            entries,
            answers: answers,
            hearing: { question in
                (question.about.hasPrefix("Person") ? [question.doubted] : ["mis"], nil)
            },
            third: .notAsked
        )
        #expect(SpellingReviewFixture.sounds(kept).prefix(2) == [["mis"], ["maɪz"]])
        // Where ours is right for the first meaning, nobody is asked about the others.
        let same = SpellingReviewFixture.apply(
            entries, answers: answers, hearing: { ([$0.doubted], nil) }, third: .notAsked)
        #expect(same.entries == entries && same.measure.doubtful.map(\.fate) == [.right])
    }

    @Test
    internal func `REQ-REV-7 another source keeps the sound, however far the new one is`() throws {
        let entries = [
            try Self.surname(),
            try Self.mies("Mies, Switzerland", .place, "maɪz", ["cmudict", "wikipedia"]),
        ]
        let silent = try Self.silent(on: entries)
        let line = try #require(
            SpellingReviewFixture.apply(entries, answers: [silent]).sayLines.first)
        let outcome = SpellingReviewFixture.apply(
            entries,
            answers: [silent, try Self.said(line, "ˌoʊvɚˈmoʊdə")],
            hearing: { ([$0.proposed ?? ""], nil) },
            third: .notAsked
        )
        #expect(SpellingReviewFixture.sounds(outcome) == [["ˌoʊvɚˈmoʊdə"], ["maɪz"]])
    }

    @Test
    internal func `REQ-REV-7 what the second reviewer wrote is what the others are asked`() throws {
        let entries = [
            try Self.surname(),
            try Self.mies("Ludwig Mies van der Rohe", .person, "maɪz", ["cmudict"]),
        ]
        let silent = try Self.silent(on: entries)
        let line = try #require(
            SpellingReviewFixture.apply(entries, answers: [silent]).sayLines.first)
        // The first reviewer says it wrong too; the second writes the right one, a third agrees.
        var proposed: [String?] = []
        let outcome = SpellingReviewFixture.apply(
            entries,
            answers: [silent, try Self.said(line, "ˈmiɛs")],
            hearing: { question in
                proposed.append(question.proposed)
                return question.about.hasPrefix("Person") ? (["mis"], nil) : ([], "mis")
            },
            third: .agreed
        )
        #expect(proposed == ["ˈmiɛs", "mis"])
        #expect(SpellingReviewFixture.sounds(outcome) == [["mis"], ["mis"]])
    }

    @Test
    internal func `REQ-REV-7 only the first sound of the first meaning, and only a guess`() throws {
        for sources in [["moby"], ["cmudict", "moby"], ["wikipedia"], ["override"], ["generated"]] {
            let entries = try Self.kosar(sources)
            let outcome = SpellingReviewFixture.apply(
                entries, answers: [try Self.silent(on: entries)])
            #expect(outcome.sayLines.isEmpty, "\(sources)")
        }
        // The place comes first here.
        let entries = Array(try Self.kosar().reversed())
        let outcome = SpellingReviewFixture.apply(entries, answers: [try Self.silent(on: entries)])
        #expect(outcome.sayLines.isEmpty)
        // One that no answer covers is asked about whole, and first.
        let whole = SpellingReviewFixture.apply(try Self.kosar(), answers: [])
        #expect(whole.sayLines.isEmpty && whole.orderLines.count == 1)
    }

    @Test
    internal func `REQ-REV-7 nothing is asked by itself while a change waits`() throws {
        let entries = try Self.kosar()
        let answer = try SpellingReviewFixture.accepted(to: entries) { question in
            #""order": [\#(try SpellingReviewFixture.number(of: .place, in: question))]"#
        }
        let waiting = SpellingReviewFixture.apply(entries, answers: [answer])
        #expect(waiting.sayLines.isEmpty && waiting.counts.waiting == 1)
        let refused = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: false)
        #expect(refused.sayLines.map(\.subject) == ["Kosar"])
    }

    @Test
    internal func `REQ-REV-7 any sound the meaning has is one of ours`() throws {
        var entries = try Self.kosar()
        entries[0] = try SpellingReviewFixture.entry(
            "Kosar",
            .name,
            [("ˈkoʊzɚ", ["cmudict"]), ("ˈkoʊsɑɹ", ["wiktionary"])],
            context: "",
            detail: "surname")
        let silent = try Self.silent(on: entries)
        let line = try #require(
            SpellingReviewFixture.apply(entries, answers: [silent]).sayLines.first)
        #expect(line.question.sounds.count == 2)
        let second = SpellingReviewFixture.apply(
            entries, answers: [silent, try Self.said(line, "ˈkoʊsɑɹ")])
        #expect(second.soundLines.isEmpty && second.entries == entries)
        // Another one is asked about with both of ours.
        let other = SpellingReviewFixture.apply(
            entries, answers: [silent, try Self.said(line, "koʊˈsɑɹ")])
        let question = try #require(other.soundLines.first).question
        #expect(question.doubted == "ˈkoʊzɚ" && question.proposed == "koʊˈsɑɹ")
        #expect(Set(question.sounds) == ["ˈkoʊzɚ", "ˈkoʊsɑɹ", "koʊˈsɑɹ"])
    }
}
