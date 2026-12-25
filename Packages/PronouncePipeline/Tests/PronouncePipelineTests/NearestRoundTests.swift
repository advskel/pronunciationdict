import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the second look at the names from around the world (REQ-REV-17, D-476).
internal struct NearestRoundTests {
    /// The text that marks such a name in a line.
    private static let mark = "from around the world"

    /// A name's entry, with a native sound if it has one.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - sounds: The American pronunciations, each with its sources.
    ///   - native: The source of the native sound, or nil for none.
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func name(
        _ spelling: String, _ sounds: [(String, [String])], native: String? = nil
    ) throws -> Entry {
        let entry = try SpellingReviewFixture.entry(
            spelling, .name, sounds, context: "", detail: nil)
        guard let native else {
            return entry
        }
        let original = try Pronunciation(
            ipa: "ɡõˈsalvɨʃ",
            language: try #require(LanguageTag("pt")),
            label: .original,
            sources: [SourceCode(rawValue: native)],
            confidence: 0.5,
            reviewed: native != "generated"
        )
        return try Entry(
            spelling: spelling, kind: .name, pronunciations: entry.pronunciations + [original])
    }

    /// The review with nothing answered.
    ///
    /// - Parameter world: The spellings that `world-names` answers.
    /// - Returns: The step.
    private static func step(world: [String]) -> ReviewStep {
        var inputs = ReviewInputs(
            answers: SpellingAnswers([], seen: []), looks: .empty, definitions: .empty)
        inputs.worldNames = AddedNames(spellings: world)
        return ReviewStep(
            inputs: inputs,
            popularity: [:],
            facts: ReviewFacts(
                names: MergeFixture.names, wordRanks: [:], placePopulations: [:], evaluation: []),
            ordinaryWords: [],
            phraseWords: PhraseWords([])
        )
    }

    /// Applies the review.
    ///
    /// - Parameters:
    ///   - entries: The entries.
    ///   - answers: The accepted answers of `order` and `say`.
    ///   - world: The spellings that `world-names` answers.
    /// - Returns: The outcome.
    private static func apply(
        _ entries: [Entry], _ answers: [SpellingAnswer], world: [String]
    ) -> ReviewOutcome {
        var inputs = ReviewInputs(
            answers: SpellingAnswers(answers, seen: []), looks: .empty, definitions: .empty)
        inputs.worldNames = AddedNames(spellings: world)
        return ReviewStep(
            inputs: inputs,
            popularity: [:],
            facts: ReviewFacts(
                names: MergeFixture.names, wordRanks: [:], placePopulations: [:], evaluation: []),
            ordinaryWords: [],
            phraseWords: PhraseWords(entries)
        )
        .apply(to: entries)
    }

    /// The answer to a line of `say` that says a name so.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - ipa: The reviewer's pronunciation, or nil when it is ours.
    /// - Returns: The answer.
    private static func said(_ line: SayLine, _ ipa: String?) -> SpellingAnswer {
        var answer = SpellingAnswer(
            key: SpellingKeys.searchKey(line.subject), fingerprint: line.fingerprint)
        answer.ipa = ipa
        return answer
    }

    @Test
    internal func `REQ-REV-17 a new name is asked in say for the nearest an American can come`()
        throws
    {
        let sounds = [("ɡənˈsɑlvəs", ["generated"]), ("ˈɡɑnsəlvz", ["generated"])]
        let entry = try Self.name("Goncalves", sounds)
        let outcome = Self.apply([entry], [], world: ["Goncalves"])
        #expect(outcome.orderLines.isEmpty)
        let line = try #require(outcome.sayLines.first)
        #expect(line.line(number: 1).hasSuffix(Self.mark))
        // The same entry of another list is a line of `order`, as ever.
        let other = Self.apply([entry], [], world: [])
        #expect(other.sayLines.isEmpty && other.orderLines.count == 1)
    }

    @Test(
        arguments: [
            ("ɡənˈsɑlvəs", 0), ("ɡɑnˈsɑlvəs", 0), ("ˈɡɑnsəlvəs", 1), ("ɡoʊnˈsɑlvɛz", 1),
            ("ɡoʊnˈkælvɪks", 1),
        ])
    internal func `REQ-REV-17 a new name two sounds off or stressed elsewhere is doubtful`(
        ipa: String, doubts: Int
    ) throws {
        let entry = try Self.name("Goncalves", [("ɡənˈsɑlvəs", ["generated"])])
        let line = try #require(Self.apply([entry], [], world: ["Goncalves"]).sayLines.first)
        let outcome = Self.apply([entry], [Self.said(line, ipa)], world: ["Goncalves"])
        #expect(outcome.soundLines.count == doubts)
        #expect(outcome.sayLines.isEmpty)
        #expect(outcome.soundLines.allSatisfy { $0.line(number: 1).contains(Self.mark) })
    }

    @Test
    internal func `REQ-REV-17 an older name with a native sound is asked once more`() throws {
        let entry = try Self.name(
            "Goncalves", [("ɡənˈsɑlvəs", ["generated"])], native: "wiktionary")
        let first = try #require(Self.apply([entry], [], world: []).sayLines.first)
        #expect(!first.line(number: 1).contains(Self.mark))
        let answered = Self.apply([entry], [Self.said(first, nil)], world: [])
        let again = try #require(answered.sayLines.first)
        #expect(again.line(number: 1).hasSuffix(Self.mark))
        #expect(again.fingerprint != first.fingerprint)
        let outcome = Self.apply(
            [entry], [Self.said(first, nil), Self.said(again, "ˈɡɑnsəlvəs")], world: [])
        #expect(outcome.sayLines.isEmpty)
        #expect(outcome.soundLines.count == 1)
    }

    @Test(arguments: [("cmudict", "wiktionary"), ("generated", "generated")])
    internal func `REQ-REV-17 a sourced sound or an AI's native one asks nothing more`(
        american: String, native: String
    ) throws {
        let entry = try Self.name("Goncalves", [("ɡənˈsɑlvəs", [american])], native: native)
        let first = try #require(Self.apply([entry], [], world: []).sayLines.first)
        #expect(Self.apply([entry], [Self.said(first, nil)], world: []).sayLines.isEmpty)
    }

    @Test
    internal func `REQ-REV-17 a new name joins a word after the answers the word has`() throws {
        let words = [
            try SpellingReviewFixture.entry("dieter", .word, [("ˈdaɪətɚ", ["misaki_gold"])]),
            try SpellingReviewFixture.entry(
                "Dieter",
                .brand,
                [("ˈdaɪətɚ", ["generated"])],
                context: "",
                detail: "Food brand"
            ),
        ]
        let name = try Self.name("Dieter", [("ˈditɚ", ["generated"])])
        // Without the name, and with it: the same question, whose answer the word may have.
        let before = try #require(Self.apply(words, [], world: []).orderLines.first)
        let first = Self.apply([name] + words, [], world: ["Dieter"])
        #expect(first.orderLines.map(\.fingerprint) == [before.fingerprint])
        #expect(first.entries == words + [name])
        let seen = SpellingAnswer(key: "dieter", fingerprint: before.fingerprint)
        let asked = Self.apply([name] + words, [seen], world: ["Dieter"])
        let line = try #require(asked.orderLines.first)
        #expect(line.fingerprint != before.fingerprint)
        #expect(asked.sayLines.isEmpty)
        // Once that is answered too, the name is asked by itself.
        let ordered = SpellingAnswer(key: "dieter", fingerprint: line.fingerprint)
        let answers = [seen, ordered]
        let last = Self.apply([name] + words, answers, world: ["Dieter"])
        #expect(last.orderLines.isEmpty)
        #expect(last.sayLines.map { $0.line(number: 1) } == ["1 | Dieter | Name · \(Self.mark)"])
        let say = try #require(last.sayLines.first)
        let outcome = Self.apply(
            [name] + words, answers + [Self.said(say, "daɪˈɛtɚ")], world: ["Dieter"])
        #expect(outcome.soundLines.map(\.subject) == ["Dieter"])
        #expect(outcome.entries == words + [name])
    }
    @Test
    internal func `REQ-REV-17 D-484 a person a source tells of stands before the AI's name`()
        throws
    {
        let person = try SpellingReviewFixture.entry(
            "Kevon",
            .person,
            [("ˈkivɑn", ["wikipedia"])],
            context: "Kevon Harris",
            detail: "American basketball player"
        )
        let guessed = try Self.name("Kevon", [("ˈkɛvən", ["generated"])])
        let step = Self.step(world: ["Kevon"])
        #expect(step.behindPersons([guessed, person]) == [person, guessed])
        #expect(step.behindPersons([person, guessed]) == [person, guessed])
        // Said the same, given by a source too, or no name of the list: the reviewers' order.
        let same = try Self.name("Kevon", [("ˈkivɑn", ["generated"])])
        let sourced = try Self.name("Kevon", [("ˈkɛvən", ["generated", "wiktionary"])])
        for name in [same, sourced] {
            #expect(step.behindPersons([name, person]) == [name, person])
        }
        #expect(Self.step(world: []).behindPersons([guessed, person]) == [guessed, person])
        // A person only the AI tells of is no better.
        let other = try SpellingReviewFixture.entry("Kevon", .person, [("ˈkivɑn", ["generated"])])
        #expect(step.behindPersons([guessed, other]) == [guessed, other])
    }
}
