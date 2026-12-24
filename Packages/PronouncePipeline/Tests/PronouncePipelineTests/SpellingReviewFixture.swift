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
                about: group,
                cards: cards,
                popularity: popularity,
                definitions: definitions,
                round: .first
            ),
            round: .first,
            usualSounds: []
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

    /// The pronunciations of each entry, in `sort` order.
    ///
    /// - Parameter outcome: The outcome of the review.
    /// - Returns: Their IPA.
    internal static func sounds(_ outcome: ReviewOutcome) -> [[String]] {
        outcome.entries.map { $0.pronunciations.map(\.ipa) }
    }

    /// The accepted answer that doubts some sounds of some entries.
    ///
    /// - Parameters:
    ///   - sounds: The sounds.
    ///   - entries: The entries.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    internal static func doubt(_ sounds: [String], of entries: [Entry]) throws -> SpellingAnswer {
        try accepted(to: entries) { question in
            let letters = try sounds.map { "\"\(try letter(of: $0, in: question))\"" }
            return #""doubt": [\#(letters.joined(separator: ", "))]"#
        }
    }

    /// Applies accepted answers of `order` and `say` to entries, no second reviewer being asked.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The answers.
    /// - Returns: The outcome.
    internal static func apply(_ entries: [Entry], answers: [SpellingAnswer]) -> ReviewOutcome {
        apply(entries, answers: answers, looks: .empty, sounds: .empty, ordinary: [])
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
        apply(entries, answers: answers, ordinary: []) { _ in agrees ? .agreed : .refused }
    }

    /// Applies accepted answers, a second reviewer having been asked of the proposed changes, also
    /// of those that a later round proposes.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The answers.
    ///   - ordinary: The words that Wiktionary has in small letters.
    ///   - judge: What the second reviewer says of a change.
    /// - Returns: The outcome.
    internal static func apply(
        _ entries: [Entry],
        answers: [SpellingAnswer],
        ordinary: [String],
        judging judge: (ReviewProposal) -> LookVerdict
    ) -> ReviewOutcome {
        var judged: [String: Bool] = [:]
        while true {
            let outcome = apply(
                entries,
                answers: answers,
                looks: LookAnswers(agreed: judged),
                sounds: .empty,
                ordinary: ordinary)
            let asked = outcome.proposals.filter { judge($0) != .notAsked }
            guard !asked.isEmpty else {
                return outcome
            }
            for proposal in asked {
                judged[proposal.identity] = judge(proposal) == .agreed
            }
        }
    }

    /// Applies accepted answers, a second reviewer having been asked of the doubtful sounds, also
    /// of those that a later round doubts.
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
        var known: [SoundAnswer] = []
        var judged: [String: Bool] = [:]
        while true {
            let outcome = apply(
                entries,
                answers: answers,
                looks: LookAnswers(agreed: judged),
                sounds: SoundAnswers(known),
                ordinary: [])
            let proposed = third == .notAsked ? [] : outcome.proposals
            guard !outcome.soundLines.isEmpty || !proposed.isEmpty else {
                return outcome
            }
            known += outcome.soundLines.map { line in
                let heard = sounds(line.question)
                return SoundAnswer(
                    identity: line.question.identity,
                    spelling: line.question.spelling,
                    right: heard.right,
                    own: heard.own
                )
            }
            for proposal in proposed {
                judged[proposal.identity] = third == .agreed
            }
        }
    }

    /// Applies accepted answers, some doubtful sounds having been asked about, and every proposed
    /// change agreed with.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The answers.
    ///   - sounds: What the second reviewers said of the doubtful sounds.
    /// - Returns: The outcome.
    internal static func apply(
        _ entries: [Entry], answers: [SpellingAnswer], sounds: SoundAnswers
    ) -> ReviewOutcome {
        var judged: [String: Bool] = [:]
        while true {
            let outcome = apply(
                entries,
                answers: answers,
                looks: LookAnswers(agreed: judged),
                sounds: sounds,
                ordinary: [])
            guard !outcome.proposals.isEmpty else {
                return outcome
            }
            for proposal in outcome.proposals {
                judged[proposal.identity] = true
            }
        }
    }

    /// Applies the review to entries.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - answers: The accepted answers of `order` and `say`.
    ///   - looks: What the second reviewers said of the changes.
    ///   - sounds: What they said of the doubtful pronunciations.
    ///   - ordinary: The words that Wiktionary has in small letters.
    /// - Returns: The outcome.
    internal static func apply(
        _ entries: [Entry],
        answers: [SpellingAnswer],
        looks: LookAnswers,
        sounds: SoundAnswers,
        ordinary: [String]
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
                names: MergeFixture.names, wordRanks: [:], placePopulations: [:], evaluation: []),
            ordinaryWords: Set(ordinary.map { ExactText(SpellingKeys.mergeKey($0)) }),
            phraseWords: PhraseWords(entries)
        )
        .apply(to: entries)
    }
}
