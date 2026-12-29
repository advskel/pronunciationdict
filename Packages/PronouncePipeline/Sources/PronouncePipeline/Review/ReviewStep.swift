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

    /// The merge keys of the headwords that Wiktionary has in small letters, which a meaning of
    /// the review is written like (REQ-REV-12).
    internal let ordinaryWords: Set<ExactText>

    /// How each word of a phrase is said alone (D-466).
    internal let phraseWords: PhraseWords

    /// What tells the well-known people of the direct calls, who get no second look (D-503).
    internal var evidence = CategoryEvidence()

    /// Lists a spelling among those to ask about.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - outcome: Where to list it.
    internal static func ask(about spelling: ReviewSpelling, in outcome: inout ReviewOutcome) {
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
        // D-526: the hero Song Jiang has the letters of the place *Songjiang*, whose answer knows
        // that spelling without him.
        let asked = entries.indices.filter { !evidence.isKnownPerson(entries[$0]) }
        let groups = Dictionary(grouping: asked) { index in
            SpellingKeys.searchKey(entries[index].spelling)
        }
        for (key, places) in groups {
            let (own, added) = split(places.map { entries[$0] })
            let spelling = spelling(key: key, entries: own, round: firstRound(of: own, key: key))
            candidates.consider(spelling)
            guard inputs.answers.covers(spelling.question) else {
                outcome.counts.stale += inputs.answers.isStale(for: spelling.question) ? 1 : 0
                Self.ask(about: spelling, in: &outcome)
                if !added.isEmpty {
                    Self.place(own + added, at: places, in: &replaced)
                }
                continue
            }
            outcome.counts.covered += 1
            Self.place(
                review(spelling, adding: added, outcome: &outcome), at: places, in: &replaced)
        }
        outcome.entries = entries.indices.flatMap { replaced[$0] ?? [entries[$0]] }
        outcome.counts.unexplained = outcome.entries.count { entry in
            !entry.sense.isEmpty && entry.detail == nil
        }
        outcome.controls = candidates.picked()
        outcome.sayLines.removeAll { line in
            inputs.unreviewedKeys.contains(SpellingKeys.searchKey(line.subject))
        }
        Self.sort(&outcome)
        return outcome
    }

    /// What the review sees of a spelling.
    ///
    /// - Parameters:
    ///   - key: Its search key.
    ///   - entries: Its entries, in `sort` order.
    ///   - round: Which question about it is asked.
    /// - Returns: The spelling.
    internal func spelling(key: String, entries: [Entry], round: ReviewRound) -> ReviewSpelling {
        let group = ReviewGroup(key: key, entries: entries)
        let cards = ReviewCards(of: group)
        return ReviewSpelling(
            group: group,
            cards: cards,
            question: OrderQuestion(
                about: group,
                cards: cards,
                popularity: popularity[key] ?? 1,
                definitions: inputs.definitions,
                round: round
            ),
            round: round,
            usualSounds: cards.shown.first.map { phraseWords.usualSounds(of: entries[$0]) } ?? []
        )
    }

    /// What the second reviewer said of a proposed change, which is listed to be asked about when
    /// nobody was asked yet (REQ-REV-10).
    ///
    /// - Parameters:
    ///   - proposed: The change.
    ///   - outcome: What to count and list in.
    /// - Returns: The verdict.
    internal func look(at proposed: ProposedChange, outcome: inout ReviewOutcome) -> LookVerdict {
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
}
