import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Hand-written entries and answers for the tests of the review's lists `order`, `say`, and `looks`
/// (`05` §4.2).
internal enum SpellingReviewFixture {
    /// Makes an entry.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - sounds: Its American sounds, each with the codes of its sources.
    ///   - context: The context.
    ///   - detail: The description; one that ends in "(AI)" is the AI's.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for an entry that breaks a rule.
    internal static func entry(
        _ spelling: String,
        _ kind: EntryKind,
        _ sounds: [(String, [String])],
        context: String,
        detail: String?
    ) throws -> Entry {
        let mark = " (AI)"
        let isFromAI = detail?.hasSuffix(mark) == true
        return try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: sounds.enumerated().map { index, sound in
                try Pronunciation(
                    ipa: sound.0,
                    language: .americanEnglish,
                    label: sound.1 == ["generated"] ? .aiAnswer : (index == 0 ? .common : .also),
                    sources: sound.1.map(SourceCode.init(rawValue:)),
                    confidence: 1,
                    reviewed: sound.1 != ["generated"]
                )
            },
            context: context,
            detail: isFromAI ? detail.map { String($0.dropLast(mark.count)) } : detail,
            isDetailFromAI: isFromAI
        )
    }

    /// Makes the entry of one use of a word split by its senses.
    ///
    /// - Parameters:
    ///   - spelling: The word.
    ///   - sounds: Its American sounds, each with the codes of its sources.
    ///   - detail: The description.
    ///   - sense: The sense.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for an entry that breaks a rule.
    internal static func use(
        _ spelling: String,
        _ sounds: [(String, [String])],
        detail: String?,
        sense: [PronunciationTag]
    ) throws -> Entry {
        let plain = try entry(spelling, .word, sounds)
        return try Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: plain.pronunciations,
            detail: detail,
            sense: sense
        )
    }

    /// Makes an entry that says no more than its kind.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - sounds: Its American sounds, each with the codes of its sources.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for an entry that breaks a rule.
    internal static func entry(
        _ spelling: String, _ kind: EntryKind, _ sounds: [(String, [String])]
    )
        throws -> Entry
    {
        try entry(spelling, kind, sounds, context: "", detail: nil)
    }

    /// The entries of *koch*: the name, a person, and a rare word that says nothing.
    ///
    /// - Returns: The entries, in `sort` order.
    /// - Throws: `EntryError`.
    internal static func koch() throws -> [Entry] {
        [
            try entry(
                "Koch",
                .name,
                [("kɑtʃ", ["cmudict"]), ("koʊk", ["wiktionary", "amepd"])],
                context: "",
                detail: "surname"),
            try entry(
                "Koch",
                .person,
                [("kɑtʃ", ["wikipedia"])],
                context: "Ed Koch",
                detail: "American politician"),
            try entry(
                "koch",
                .science,
                [("kɔk", ["generated"])],
                context: "",
                detail: "Bird (AI)"),
        ]
    }

    /// The review of a spelling whose popularity is 100.
    ///
    /// - Parameter entries: Its entries, in `sort` order.
    /// - Returns: The spelling.
    internal static func spelling(_ entries: [Entry]) -> ReviewSpelling {
        spelling(entries, popularity: 100, definitions: .empty)
    }

    /// The review of a spelling.
    ///
    /// - Parameters:
    ///   - entries: Its entries, in `sort` order.
    ///   - popularity: Its popularity.
    ///   - definitions: The definitions of split words.
    /// - Returns: The spelling.
    internal static func spelling(
        _ entries: [Entry], popularity: Int, definitions: WordDefinitions
    ) -> ReviewSpelling {
        let key = SpellingKeys.searchKey(entries[0].spelling)
        let group = ReviewGroup(key: key, entries: entries)
        let cards = ReviewCards(of: group)
        return ReviewSpelling(
            group: group,
            cards: cards,
            question: OrderQuestion(
                about: group, cards: cards, popularity: popularity, definitions: definitions)
        )
    }

    /// The number a line gives a meaning.
    ///
    /// - Parameters:
    ///   - kind: The meaning's kind.
    ///   - question: The line.
    /// - Returns: The number.
    /// - Throws: An error when the line has no such meaning.
    internal static func number(of kind: EntryKind, in question: OrderQuestion) throws -> Int {
        try #require(question.meanings.firstIndex { $0.kind == kind.code }) + 1
    }

    /// The letter a line gives a sound.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - question: The line.
    /// - Returns: The letter.
    /// - Throws: An error when the line has no such sound.
    internal static func letter(of ipa: String, in question: OrderQuestion) throws -> String {
        OrderQuestion.letter(try #require(question.sounds.firstIndex(of: ipa)))
    }

    /// Reads an answer as a subagent writes it.
    ///
    /// - Parameter json: The line.
    /// - Returns: The answer.
    /// - Throws: An error for a line that is no answer.
    internal static func answer(_ json: String) throws -> SpellingAnswerLine {
        try JSONDecoder().decode(SpellingAnswerLine.self, from: Data(json.utf8))
    }

    /// What is kept of an answer to a line of `order`.
    ///
    /// - Parameters:
    ///   - json: The answer, without its number.
    ///   - question: The line.
    /// - Returns: The answer to save, or nil for one that fails.
    /// - Throws: An error for a line that is no answer.
    internal static func kept(_ json: String, for question: OrderQuestion) throws
        -> SpellingAnswer?
    {
        let verdict = OrderLine(question: question).verdict(
            on: try answer(#"{"n": 1, "# + json + "}"))
        guard case .kept(let kept) = verdict else {
            return nil
        }
        return kept
    }

    /// The accepted answer about some entries, made with the numbers and letters of its line.
    ///
    /// - Parameters:
    ///   - entries: The entries.
    ///   - json: What gives the answer, without its number, from the line.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    internal static func accepted(
        to entries: [Entry], _ json: (OrderQuestion) throws -> String
    ) throws -> SpellingAnswer {
        let question = spelling(entries).question
        return try #require(try kept(try json(question), for: question))
    }

    /// Applies accepted answers of `order` and `say` to entries, no second reviewer being asked.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The answers.
    /// - Returns: The outcome.
    internal static func apply(_ entries: [Entry], answers: [SpellingAnswer]) -> ReviewOutcome {
        apply(entries, answers: answers, looks: .empty)
    }

    /// Applies accepted answers, every proposed change having been asked of a second reviewer.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The answers.
    ///   - agrees: Whether the second reviewer picked each proposed version.
    /// - Returns: The outcome.
    internal static func apply(_ entries: [Entry], answers: [SpellingAnswer], agreeing agrees: Bool)
        -> ReviewOutcome
    {
        let proposals = apply(entries, answers: answers).proposals
        let looks = Dictionary(proposals.map { ($0.identity, agrees) }) { first, _ in first }
        return apply(entries, answers: answers, looks: LookAnswers(agreed: looks))
    }

    /// Applies accepted answers, a second reviewer having been asked of the doubtful sounds.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The answers.
    ///   - sounds: The pronunciations the second reviewer finds right in each question, and the
    ///     reviewer's own where none is.
    ///   - third: What a third reviewer says of a pronunciation that the second writes.
    /// - Returns: The outcome.
    internal static func apply(
        _ entries: [Entry],
        answers: [SpellingAnswer],
        hearing sounds: (SoundQuestion) -> (right: [String], own: String?),
        third: LookVerdict
    ) -> ReviewOutcome {
        let asked = apply(entries, answers: answers).soundLines.map(\.question)
        let given = asked.map { question in
            let heard = sounds(question)
            return SoundAnswer(
                identity: question.identity,
                spelling: question.spelling,
                right: heard.right,
                own: heard.own
            )
        }
        let known = SoundAnswers(given)
        let outcome = apply(entries, answers: answers, looks: .empty, sounds: known)
        guard third != .notAsked else {
            return outcome
        }
        let agreed = outcome.proposals.map { ($0.identity, third == .agreed) }
        let looks = Dictionary(agreed) { first, _ in first }
        return apply(
            entries, answers: answers, looks: LookAnswers(agreed: looks), sounds: known)
    }

    /// Applies the review to entries.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The accepted answers of `order` and `say`.
    ///   - looks: What the second reviewers said of the changes.
    ///   - sounds: What they said of the doubtful pronunciations.
    /// - Returns: The outcome.
    private static func apply(
        _ entries: [Entry],
        answers: [SpellingAnswer],
        looks: LookAnswers,
        sounds: SoundAnswers = .empty
    ) -> ReviewOutcome {
        ReviewStep(
            inputs: ReviewInputs(
                answers: SpellingAnswers(answers, seen: []),
                looks: looks,
                definitions: .empty,
                sounds: sounds
            ),
            popularity: [:],
            facts: ReviewFacts(
                names: MergeFixture.names, wordRanks: [:], placePopulations: [:], evaluation: [])
        )
        .apply(to: entries)
    }
}
