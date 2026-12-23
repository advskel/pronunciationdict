import PronounceKit

/// The last step of the merge (REQ-REV-12): puts each reviewed spelling in the order two reviewers
/// agree on, with what they put right, and lists what is still to be asked (REQ-REV-5, REQ-REV-7,
/// REQ-REV-10).
internal struct ReviewStep {
    /// The accepted answers and the definitions.
    internal let inputs: ReviewInputs

    /// The popularity of each search key (P-SRCH-7).
    internal let popularity: [String: Int]

    /// What makes a hidden line's answer certain (REQ-REV-11).
    internal let facts: ReviewFacts

    /// Lists a spelling among those to ask about.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - outcome: Where to list it.
    private static func ask(about spelling: ReviewSpelling, in outcome: inout ReviewOutcome) {
        if spelling.list == .order {
            outcome.orderLines.append(OrderLine(question: spelling.question))
        } else {
            outcome.sayLines.append(SayLine(question: spelling.question))
        }
    }

    /// Puts a spelling's entries in the places they hold (REQ-REV-12): with fewer, the last places
    /// stay empty; with more, the last place takes the rest.
    ///
    /// - Parameters:
    ///   - entries: The entries, in their new order.
    ///   - places: The places the spelling's entries held, in order.
    ///   - replaced: What stands in each place.
    private static func place(
        _ entries: [Entry], at places: [Int], in replaced: inout [Int: [Entry]]
    ) {
        for (number, place) in places.enumerated() {
            let isLast = number == places.count - 1
            let own = entries.dropFirst(number)
            replaced[place] = Array(isLast ? own : own.prefix(1))
        }
    }

    /// Puts what is to be asked in the order it is asked.
    ///
    /// - Parameter outcome: The outcome.
    private static func sort(_ outcome: inout ReviewOutcome) {
        let precedes = { (one: OrderQuestion, other: OrderQuestion) in
            one.popularity == other.popularity
                ? one.spelling.precedesInCodePoints(other.spelling)
                : one.popularity > other.popularity
        }
        outcome.orderLines.sort { precedes($0.question, $1.question) }
        outcome.sayLines.sort { one, other in
            one.isAskedFirst == other.isAskedFirst
                ? precedes(one.question, other.question) : one.isAskedFirst
        }
        outcome.proposals = ReviewProposal.inOrder(outcome.proposals)
        outcome.soundLines.sort { one, other in
            let names = [one, other].map { "\($0.subject)\t\($0.fingerprint)" }
            return one.question.popularity == other.question.popularity
                ? names[0].precedesInCodePoints(names[1])
                : one.question.popularity > other.question.popularity
        }
    }

    /// Applies the review.
    ///
    /// - Parameter entries: The entries, in the order of REQ-IDX-3.
    /// - Returns: The entries as they become, and what is to be asked.
    internal func apply(to entries: [Entry]) -> ReviewOutcome {
        var outcome = ReviewOutcome()
        var candidates = ReviewControlCandidates(facts: facts, entries: entries)
        // What stands in place of an entry; an entry without a line here stays.
        var replaced: [Int: [Entry]] = [:]
        let groups = Dictionary(grouping: entries.indices) { index in
            SpellingKeys.searchKey(entries[index].spelling)
        }
        for (key, places) in groups {
            let spelling = spelling(key: key, entries: places.map { entries[$0] })
            candidates.consider(spelling)
            guard inputs.answers.fingerprints.contains(spelling.group.fingerprint) else {
                outcome.counts.stale += inputs.answers.isStale(for: spelling.group) ? 1 : 0
                Self.ask(about: spelling, in: &outcome)
                continue
            }
            outcome.counts.covered += 1
            let answer = inputs.answers.answer(for: spelling.group)
            outcome.measure.add(spelling, answer: answer)
            if let answer {
                let changed = change(spelling, by: answer, outcome: &outcome)
                Self.place(changed, at: places, in: &replaced)
            }
        }
        outcome.entries = entries.indices.flatMap { replaced[$0] ?? [entries[$0]] }
        outcome.counts.unexplained = outcome.entries.count { entry in
            !entry.sense.isEmpty && entry.detail == nil
        }
        outcome.controls = candidates.picked()
        Self.sort(&outcome)
        return outcome
    }

    /// What the review sees of a spelling.
    ///
    /// - Parameters:
    ///   - key: Its search key.
    ///   - entries: Its entries, in `sort` order.
    /// - Returns: The spelling.
    private func spelling(key: String, entries: [Entry]) -> ReviewSpelling {
        let group = ReviewGroup(key: key, entries: entries)
        let cards = ReviewCards(of: group)
        return ReviewSpelling(
            group: group,
            cards: cards,
            question: OrderQuestion(
                about: group,
                cards: cards,
                popularity: popularity[key] ?? 1,
                definitions: inputs.definitions
            )
        )
    }

    /// What the second reviewer said of a proposed change, which is listed to be asked about when
    /// nobody was asked yet (REQ-REV-10).
    ///
    /// - Parameters:
    ///   - proposed: The change.
    ///   - outcome: What to count and list in.
    /// - Returns: The verdict.
    private func look(at proposed: ProposedChange, outcome: inout ReviewOutcome) -> LookVerdict {
        let verdict = inputs.looks.verdict(on: proposed.proposal)
        switch verdict {
        case .agreed:
            break

        case .notAsked:
            outcome.counts.waiting += 1
            outcome.proposals.append(proposed.proposal)

        case .refused:
            outcome.counts.refused += 1
        }
        return verdict
    }

    /// What becomes of a doubtful pronunciation (REQ-REV-15): it is changed when two reviewers
    /// agree that it is wrong and on what is right, and is listed to be asked about when no second
    /// one was.
    ///
    /// - Parameters:
    ///   - doubt: The pronunciation.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: What became of it, and the change to make, if any.
    private func settle(
        _ doubt: SoundDoubt, of spelling: ReviewSpelling, outcome: inout ReviewOutcome
    ) -> (fate: SoundFate, change: ReviewChange?) {
        guard doubt.isAsked else {
            return (.notAsked, nil)
        }
        guard let answer = inputs.sounds.answer(to: doubt.question) else {
            outcome.soundLines.append(SoundLine(question: doubt.question))
            return (.waiting, nil)
        }
        if let change = doubt.change(by: answer) {
            return (.changed, change)
        }
        guard answer.right.isEmpty else {
            return (answer.right.contains(doubt.question.doubted) ? .right : .unsettled, nil)
        }
        guard let proposed = answer.own.flatMap({ spelling.proposal(for: doubt, own: $0) }) else {
            return (.unsettled, nil)
        }
        return switch look(at: proposed, outcome: &outcome) {
        case .agreed:
            (.changed, proposed.change)

        case .notAsked:
            (.waiting, nil)

        case .refused:
            (.unsettled, nil)
        }
    }

    /// Makes the changes of a spelling that the second reviewer agrees with, and lists those to
    /// ask about (REQ-REV-10, REQ-REV-15).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - answer: Its accepted answer.
    ///   - outcome: What to count and list in.
    /// - Returns: The spelling's entries.
    private func change(
        _ spelling: ReviewSpelling, by answer: SpellingAnswer, outcome: inout ReviewOutcome
    ) -> [Entry] {
        var agreed: [ReviewChange] = []
        for proposed in spelling.changes(by: answer)
        where look(at: proposed, outcome: &outcome) == .agreed {
            agreed.append(proposed.change)
        }
        for doubt in spelling.doubts(by: answer) {
            let settled = settle(doubt, of: spelling, outcome: &outcome)
            outcome.measure.list(doubt, fate: settled.fate)
            agreed += settled.change.map { [$0] } ?? []
        }
        var application = ReviewApplication(spelling)
        application.make(agreed)
        for name in application.made {
            outcome.counts.made[name, default: 0] += 1
        }
        outcome.counts.impossible += application.impossible
        return application.entries
    }
}
