import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what two reviewers change in a doubtful pronunciation (REQ-REV-14, REQ-REV-15, D-454).
internal struct DoubtfulSoundTests {
    /// The pronunciations of an entry, with their labels and sources.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The lines, such as "ˈsæmjəl common cmudict".
    private static func sounds(_ entry: Entry) -> [String] {
        entry.pronunciations.map { sound in
            ([sound.ipa, sound.label.code] + sound.sources.map(\.rawValue))
                .joined(separator: " ")
        }
    }

    /// The accepted answer that doubts one sound of some entries.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - entries: The entries.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    private static func doubt(_ ipa: String, of entries: [Entry]) throws -> SpellingAnswer {
        let question = SpellingReviewFixture.spelling(entries).question
        let letter = try SpellingReviewFixture.letter(of: ipa, in: question)
        return try #require(
            try SpellingReviewFixture.kept(#""doubt": ["\#(letter)"]"#, for: question))
    }

    /// The accepted answer of `say` that gives an entry another sound than ours.
    ///
    /// - Parameters:
    ///   - ipa: The reviewer's sound.
    ///   - entry: The entry.
    /// - Returns: The answer.
    private static func said(_ ipa: String, of entry: Entry) -> SpellingAnswer {
        let question = SpellingReviewFixture.spelling([entry]).question
        var answer = SpellingAnswer(
            key: SpellingKeys.searchKey(entry.spelling), fingerprint: question.fingerprint)
        answer.ipa = ipa
        return answer
    }

    /// The name *Samuel*, to which Moby also gives the sound of *Samoa*.
    ///
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func samuel() throws -> Entry {
        try SpellingReviewFixture.entry(
            "Samuel", .name, [("ˈsæmjəl", ["cmudict"]), ("səˈmoʊə", ["moby"])])
    }

    @Test
    internal func `REQ-REV-15 a doubted sound goes when the second reviewer finds it wrong too`()
        throws
    {
        let entry = try Self.samuel()
        let answer = try Self.doubt("səˈmoʊə", of: [entry])
        let asked = SpellingReviewFixture.apply([entry], answers: [answer])
        #expect(asked.entries == [entry])
        #expect(asked.soundLines.map(\.question.doubted) == ["səˈmoʊə"])
        #expect(asked.soundLines.first?.question.sounds.count == 2)
        #expect(asked.measure.doubtful.map(\.fate) == [.waiting])
        let agreed = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: { _ in (["ˈsæmjəl"], nil) }, third: .notAsked)
        #expect(agreed.entries.map(Self.sounds) == [["ˈsæmjəl common cmudict"]])
        #expect(agreed.counts.made == ["wrong pronunciations left out": 1])
        #expect(agreed.measure.doubtful.map(\.fate) == [.changed] && agreed.soundLines.isEmpty)
        let refused = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: { ($0.sounds, nil) }, third: .notAsked)
        #expect(refused.entries == [entry])
        #expect(refused.measure.doubtful.map(\.fate) == [.right])
    }

    @Test
    internal func `REQ-REV-15 when the first sound goes, the next is the common one`() throws {
        let entry = try SpellingReviewFixture.entry(
            "basting", .word, [("ˈbæstɪŋ", ["misaki_gold"]), ("ˈbeɪstɪŋ", ["moby"])])
        let answer = try Self.doubt("ˈbæstɪŋ", of: [entry])
        let outcome = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: { _ in (["ˈbeɪstɪŋ"], nil) }, third: .notAsked)
        #expect(outcome.entries.map(Self.sounds) == [["ˈbeɪstɪŋ common moby"]])
    }

    @Test
    internal func `REQ-REV-15 a meaning's only sound gives way to that of another meaning`()
        throws
    {
        let entries = [
            try SpellingReviewFixture.entry("Powell", .name, [("ˈpaʊəl", ["cmudict"])]),
            try SpellingReviewFixture.entry(
                "Powell",
                .place,
                [("pæl", ["wikipedia"])],
                context: "Powell, Wyoming",
                detail: nil),
        ]
        let answer = try Self.doubt("pæl", of: entries)
        let asked = SpellingReviewFixture.apply(entries, answers: [answer]).soundLines
        #expect(asked.map { $0.question.sounds.sorted() } == [["pæl", "ˈpaʊəl"]])
        // The town's own sound is a guide's, which the line says; the surname's is not.
        #expect(asked.map(\.question.guided) == [["pæl"]])
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [answer], hearing: { _ in (["ˈpaʊəl"], nil) }, third: .notAsked)
        #expect(
            outcome.entries.map(Self.sounds) == [
                ["ˈpaʊəl common cmudict"], ["ˈpaʊəl common cmudict"],
            ])
        #expect(outcome.counts.made == ["wrong pronunciations replaced": 1])
    }

    @Test
    internal func `REQ-REV-15 a sound far from the first reviewer's is replaced when two agree`()
        throws
    {
        let entry = try SpellingReviewFixture.entry(
            "Krejci", .name, [("ˈkɹɛdʒsi", ["amepd", "cmudict"])])
        let answer = Self.said("ˈkɹeɪtʃi", of: entry)
        let outcome = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: { _ in (["ˈkɹeɪtʃi"], nil) }, third: .notAsked)
        #expect(outcome.entries.map(Self.sounds) == [["ˈkɹeɪtʃi ai generated"]])
        #expect(outcome.entries.flatMap(\.pronunciations).map(\.reviewed) == [false])
        // When both would do, or ours is right, ours stays: a reviewer's own is never added.
        for right in [["ˈkɹɛdʒsi", "ˈkɹeɪtʃi"], ["ˈkɹɛdʒsi"], []] {
            let kept = SpellingReviewFixture.apply(
                [entry], answers: [answer], hearing: { _ in (right, nil) }, third: .notAsked)
            #expect(kept.entries == [entry])
            #expect(kept.measure.doubtful.map(\.fate) == [right.isEmpty ? .unsettled : .right])
        }
    }

    @Test
    internal func `REQ-REV-15 a near sound is in doubt only where CMUdict alone gives ours`()
        throws
    {
        // Kosar is said ˈkoʊsɑɹ; CMUdict's guess is one sound off, as many of its names are.
        let given = [
            (["cmudict"], true), (["amepd", "cmudict"], true), (["moby"], false),
            (["cmudict", "wiktionary"], false), (["generated", "cmudict"], false),
        ]
        for (sources, isAsked) in given {
            let entry = try SpellingReviewFixture.entry("Kosar", .name, [("ˈkoʊzɑɹ", sources)])
            let near = SpellingReviewFixture.apply(
                [entry], answers: [Self.said("ˈkoʊsɑɹ", of: entry)])
            #expect(near.soundLines.map(\.question.proposed) == (isAsked ? ["ˈkoʊsɑɹ"] : []))
            #expect(near.measure.doubtful.count == near.soundLines.count)
            // Two sounds off, or the stress, is no nearer to a doubt.
            let twoOff = SpellingReviewFixture.apply(
                [entry], answers: [Self.said("koʊˈsɑɹ", of: entry)])
            #expect(twoOff.soundLines.isEmpty != isAsked)
            // Another way to write the same sound is no difference (REQ-MRG-2).
            let same = SpellingReviewFixture.apply(
                [entry], answers: [Self.said("ˈkoʊˌzɑɹ", of: entry)])
            #expect(same.soundLines.isEmpty && same.measure.doubtful.isEmpty)
        }
    }

    @Test
    internal func `REQ-REV-15 a sound the second reviewer writes is asked of a third`() throws {
        let entry = try SpellingReviewFixture.entry(
            "Cholmondeley", .name, [("ˈkɑlmənˌdeɪli", ["moby"])])
        let answer = Self.said("ˈtʃoʊlməndli", of: entry)
        let hear = { (_: SoundQuestion) -> ([String], String?) in ([], "ˈtʃʌmli") }
        let asked = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: hear, third: .notAsked)
        #expect(asked.entries == [entry] && asked.counts.waiting == 1)
        #expect(asked.proposals.map(\.list) == ["sounds"])
        let proposal = try #require(asked.proposals.first)
        #expect(proposal.today.hasSuffix("/ˈkɑlmənˌdeɪli/"))
        #expect(proposal.proposed.hasSuffix("/ˈtʃʌmli/"))
        // The question names no sound, which would tell which version is today's.
        #expect(proposal.about == "how do most Americans say meaning 1? 1 Name")
        #expect(asked.measure.doubtful.map(\.fate) == [.waiting])
        let agreed = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: hear, third: .agreed)
        #expect(agreed.entries.map(Self.sounds) == [["ˈtʃʌmli ai generated"]])
        #expect(agreed.measure.doubtful.map(\.fate) == [.changed])
        let refused = SpellingReviewFixture.apply(
            [entry], answers: [answer], hearing: hear, third: .refused)
        #expect(refused.entries == [entry])
        #expect(refused.measure.doubtful.map(\.fate) == [.unsettled])
    }

    @Test
    internal func `REQ-REV-15 the override list and a hand-checked list are not asked about`()
        throws
    {
        for (source, isAsked) in [("override", false), ("misaki_gold", false), ("moby", true)] {
            let entry = try SpellingReviewFixture.entry("Krejci", .name, [("ˈkɹɛdʒsi", [source])])
            let outcome = SpellingReviewFixture.apply(
                [entry], answers: [Self.said("ˈkɹeɪtʃi", of: entry)])
            #expect(outcome.soundLines.isEmpty != isAsked)
            #expect(outcome.measure.doubtful.map(\.fate) == [isAsked ? .waiting : .notAsked])
        }
        // A sound the first reviewer calls wrong is asked about, whichever list gives it.
        let entry = try SpellingReviewFixture.entry(
            "basting", .word, [("ˈbeɪstɪŋ", ["moby"]), ("ˈbæstɪŋ", ["misaki_gold"])])
        let doubted = SpellingReviewFixture.apply(
            [entry], answers: [try Self.doubt("ˈbæstɪŋ", of: [entry])])
        #expect(doubted.soundLines.count == 1)
    }

    @Test
    internal func `REQ-REV-14 the list says what became of each, the most popular first`() throws {
        let entry = try Self.samuel()
        let outcome = SpellingReviewFixture.apply(
            [entry],
            answers: [try Self.doubt("səˈmoʊə", of: [entry])],
            hearing: { _ in (["ˈsæmjəl"], nil) },
            third: .notAsked
        )
        let lines = outcome.measure.doubtfulText().split(separator: "\n").map(String.init)
        #expect(lines.first == DoubtfulSound.header && lines.first?.hasSuffix("second") == true)
        #expect(lines.last == "1\tSamuel\tname\t\tsəˈmoʊə\tmoby\tdoubted\tchanged")
    }
}
