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
        outcome.proposals.sort { one, other in
            one.popularity == other.popularity
                ? [one.subject, one.identity].joined(separator: "\t")
                    .precedesInCodePoints([other.subject, other.identity].joined(separator: "\t"))
                : one.popularity > other.popularity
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

    /// Makes the changes of a spelling that the second reviewer agrees with, and lists those to
    /// ask about (REQ-REV-10).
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
        for proposed in spelling.changes(by: answer) {
            switch inputs.looks.verdict(on: proposed.proposal) {
            case .agreed:
                agreed.append(proposed.change)

            case .notAsked:
                outcome.counts.waiting += 1
                outcome.proposals.append(proposed.proposal)

            case .refused:
                outcome.counts.refused += 1
            }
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
