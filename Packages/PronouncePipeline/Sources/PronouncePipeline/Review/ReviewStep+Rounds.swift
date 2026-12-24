import PronounceKit

/// The rounds of the review of one spelling (REQ-REV-12): its accepted answer; the question once
/// more, where that answer added a meaning or left a use without words (REQ-REV-13, D-458); and
/// its first sound by itself, where only CMUdict gives it (REQ-REV-7, D-456).
///
/// A round is asked about only when nothing of the rounds before it waits for a reviewer, whose
/// answer could change what it asks.
extension ReviewStep {
    /// What a spelling is after a round.
    private struct Reviewed {
        /// Its entries, in `sort` order.
        var entries: [Entry]

        /// The spelling of the meaning that an answer puts first (REQ-IDX-4).
        var leading: String?

        /// Whether an answer added a meaning.
        let hasAddition: Bool

        /// Whether nothing of the rounds so far waits for a reviewer.
        var isSettled: Bool
    }

    /// The spelling of the meaning that an answer puts first, where a second reviewer agrees or
    /// the cards show it first already (REQ-IDX-4, D-457).
    ///
    /// - Parameters:
    ///   - spelling: The spelling as the answer saw it.
    ///   - answer: The answer.
    ///   - application: What it became.
    /// - Returns: The spelling, or nil when the answer puts nothing first.
    private static func leading(
        of spelling: ReviewSpelling, by answer: SpellingAnswer, in application: ReviewApplication
    ) -> String? {
        let order = spelling.order(by: answer)
        return order.first.flatMap { first in
            let isShown = spelling.cards.shown.first.map { spelling.group.places[$0] } == first
            return isShown || application.made.contains(.order(order))
                ? application.spelling(at: first) : nil
        }
    }

    /// Reviews a spelling that an accepted chunk covers.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: Its entries, in `sort` order.
    internal func review(_ spelling: ReviewSpelling, outcome: inout ReviewOutcome) -> [Entry] {
        let open = outcome.openQuestions
        let found = inputs.answers.answer(to: spelling.question)
        outcome.measure.add(spelling, answer: found)
        let answer =
            found
            ?? SpellingAnswer(
                key: spelling.group.key, fingerprint: spelling.question.fingerprint)
        let application = change(spelling, by: answer, outcome: &outcome)
        var reviewed = Reviewed(
            entries: application.entries,
            leading: Self.leading(of: spelling, by: answer, in: application),
            hasAddition: application.hasAddition,
            isSettled: outcome.openQuestions == open
        )
        askAgain(about: &reviewed, after: spelling, answered: answer, outcome: &outcome)
        if reviewed.isSettled, spelling.list == .order {
            reviewed.entries = heard(reviewed.entries, key: spelling.group.key, outcome: &outcome)
        }
        outcome.leading[spelling.group.key] = reviewed.leading
        return reviewed.entries
    }

    /// The second round: the question once more, about the spelling as the first answer left it.
    ///
    /// Its answer adds nothing, so that it is the last, and does not doubt what the first did.
    ///
    /// - Parameters:
    ///   - reviewed: What the spelling is, which the answer changes.
    ///   - first: The spelling as it was.
    ///   - answer: The first answer.
    ///   - outcome: What to count and list in.
    private func askAgain(
        about reviewed: inout Reviewed,
        after first: ReviewSpelling,
        answered answer: SpellingAnswer,
        outcome: inout ReviewOutcome
    ) {
        guard reviewed.hasAddition || ReviewGroup.hasUntoldUse(among: reviewed.entries) else {
            return
        }
        let again = spelling(key: first.group.key, entries: reviewed.entries, round: .again)
        guard again.question.fingerprint != first.question.fingerprint else {
            return
        }
        guard inputs.answers.covers(again.question) else {
            if reviewed.isSettled {
                Self.ask(about: again, in: &outcome)
            }
            reviewed.isSettled = false
            return
        }
        guard var later = inputs.answers.answer(to: again.question) else {
            return
        }
        later.additions = []
        later.doubts.removeAll(where: answer.doubts.contains)
        let open = outcome.openQuestions
        let application = change(again, by: later, outcome: &outcome)
        reviewed.entries = application.entries
        reviewed.leading =
            Self.leading(of: again, by: later, in: application) ?? reviewed.leading
        reviewed.isSettled = reviewed.isSettled && outcome.openQuestions == open
    }

    /// The third round: the first sound of the first meaning by itself, where only CMUdict gives
    /// it, whose names are as often wrong as right (REQ-REV-7, D-456).
    ///
    /// A line of `order` shows our sounds, and a reviewer who sees a plausible one seldom doubts
    /// it; so a line of `say` asks about the meaning alone, and only how its answer says it counts.
    ///
    /// - Parameters:
    ///   - entries: The spelling's entries.
    ///   - key: Its search key.
    ///   - outcome: What to count and list in.
    /// - Returns: The entries.
    private func heard(_ entries: [Entry], key: String, outcome: inout ReviewOutcome) -> [Entry] {
        guard entries.contains(where: { $0.firstSound?.isGuessed == true }) else {
            return entries
        }
        let whole = spelling(key: key, entries: entries, round: .first)
        guard let index = whole.cards.shown.first, entries[index].firstSound?.isGuessed == true
        else {
            return entries
        }
        let alone = spelling(key: key, entries: [entries[index]], round: .heard)
        guard inputs.answers.covers(alone.question) else {
            Self.ask(about: alone, in: &outcome)
            return entries
        }
        guard let answer = inputs.answers.answer(to: alone.question) else {
            return entries
        }
        let place = whole.group.places[index]
        let doubts = settled(alone.heard(by: answer), of: alone, outcome: &outcome)
            .map { $0.moved(to: place) }
        return make([], settling: doubts, in: whole, outcome: &outcome).entries
    }

    /// Makes the changes of a spelling that the second reviewer agrees with, and lists those to
    /// ask about (REQ-REV-10, REQ-REV-15).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - answer: Its accepted answer.
    ///   - outcome: What to count and list in.
    /// - Returns: The spelling with the changes.
    private func change(
        _ spelling: ReviewSpelling, by answer: SpellingAnswer, outcome: inout ReviewOutcome
    ) -> ReviewApplication {
        var agreed: [ReviewChange] = []
        for proposed in spelling.changes(by: answer)
        where look(at: proposed, outcome: &outcome) == .agreed {
            agreed.append(proposed.change)
        }
        let doubts = settled(spelling.doubts(by: answer), of: spelling, outcome: &outcome)
        var application = make(agreed, settling: doubts, in: spelling, outcome: &outcome)
        if application.hasAddition, spelling.order(by: answer).isEmpty {
            application.putGeneralFirst()
        }
        return application
    }

    /// Makes changes, counts them, and lists what became of the doubtful pronunciations.
    ///
    /// - Parameters:
    ///   - changes: The changes two reviewers agree on, but for those of a pronunciation.
    ///   - doubts: The doubtful pronunciations with theirs.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: The spelling with the changes.
    private func make(
        _ changes: [ReviewChange],
        settling doubts: [SettledDoubt],
        in spelling: ReviewSpelling,
        outcome: inout ReviewOutcome
    ) -> ReviewApplication {
        var application = ReviewApplication(spelling, ordinaryWords: ordinaryWords)
        application.make(changes + doubts.compactMap(\.change))
        application.changeHidden(at: spelling.hidden)
        for change in application.made {
            outcome.counts.made[change.name, default: 0] += 1
        }
        outcome.counts.impossible += application.unmade.count
        for settled in doubts {
            // One that could not be made changed nothing.
            let isUnmade = settled.change.map(application.unmade.contains) == true
            outcome.measure.list(settled.doubt, fate: isUnmade ? .unsettled : settled.fate)
        }
        return application
    }
}
