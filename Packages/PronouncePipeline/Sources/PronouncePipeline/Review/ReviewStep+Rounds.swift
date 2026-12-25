import PronounceKit

/// The rounds of the review of one spelling (REQ-REV-12): its accepted answer; the question once
/// more, where that answer added a meaning or left a use without words (REQ-REV-13, D-458); its
/// first sound by itself, where only CMUdict gives it (REQ-REV-7, D-456); and the question with the
/// names from around the world that share the spelling (REQ-REV-17).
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
    ///   - added: The names from around the world that share it and that it does not tell of.
    ///   - outcome: What to count and list in.
    /// - Returns: Its entries, in `sort` order.
    internal func review(
        _ spelling: ReviewSpelling, adding added: [Entry], outcome: inout ReviewOutcome
    ) -> [Entry] {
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
            reviewed.entries = phrases(
                in: reviewed.entries, key: spelling.group.key, outcome: &outcome)
        }
        join(added, to: &reviewed, key: spelling.group.key, outcome: &outcome)
        if reviewed.isSettled, spelling.round != .world {
            reviewed.entries = nearest(
                in: reviewed.entries, key: spelling.group.key, outcome: &outcome)
        }
        let ordered = behindPersons(reviewed.entries)
        if ordered.first != reviewed.entries.first, reviewed.leading != nil {
            reviewed.leading = ordered.first?.spelling
        }
        outcome.leading[spelling.group.key] = reviewed.leading
        return ordered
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

    /// The round of the names from around the world: they come after what the spelling was before
    /// them, and the question is asked once more with them, so that the answers accepted before
    /// they came keep what they say of the others (REQ-REV-17, D-470).
    ///
    /// - Parameters:
    ///   - added: The names.
    ///   - reviewed: What the spelling is, which gets them.
    ///   - key: Its search key.
    ///   - outcome: What to count and list in.
    private func join(
        _ added: [Entry],
        to reviewed: inout Reviewed,
        key: String,
        outcome: inout ReviewOutcome
    ) {
        // A name that the review made of another meaning is there already.
        let names = Set(
            reviewed.entries.filter { $0.kind == .name }.map { ExactText($0.spelling) })
        let new = added.filter { !names.contains(ExactText($0.spelling)) }
        guard !new.isEmpty else {
            return
        }
        // REQ-MRG-12: a word inside a longer name needs no entry of its own beside a name.
        reviewed.entries.removeAll { entry in
            !entry.isDetailFromAI
                && entry.detail?.hasPrefix(PipelineConstants.innerWordDetail) == true
        }
        reviewed.entries += new
        guard reviewed.isSettled else {
            return
        }
        let whole = spelling(key: key, entries: reviewed.entries, round: .again)
        guard whole.list == .order else {
            return
        }
        guard inputs.answers.covers(whole.question) else {
            Self.ask(about: whole, in: &outcome)
            reviewed.isSettled = false
            return
        }
        guard var answer = inputs.answers.answer(to: whole.question) else {
            return
        }
        answer.additions = []
        let open = outcome.openQuestions
        let application = change(whole, by: answer, outcome: &outcome)
        reviewed.entries = application.entries
        reviewed.leading =
            Self.leading(of: whole, by: answer, in: application) ?? reviewed.leading
        reviewed.isSettled = outcome.openQuestions == open
    }

    /// The third round: the first sound of the first meaning by itself, where only CMUdict gives
    /// it, whose names are as often wrong as right (REQ-REV-7, D-456).
    ///
    /// A line of `order` shows our sounds, and a reviewer who sees a plausible one seldom doubts
    /// it; so a line of `say` asks about the meaning alone, and only how its answer says it counts.
    /// Where two reviewers replace the sound, the second is asked about each other meaning that has
    /// the same guess: the town *Fajardo* kept what the surname had lost, on a card of its own.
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
        var doubts = settled(index, of: whole, by: answer, outcome: &outcome)
        if case .replacement(_, let ours, let right)? = doubts.first?.change {
            var heard = answer
            heard.ipa = right
            for other in whole.cards.shown.dropFirst() {
                let first = entries[other].firstSound
                if first?.isGuessed == true, first?.isSound(ours) == true {
                    doubts += settled(other, of: whole, by: heard, outcome: &outcome)
                }
            }
        }
        return make([], settling: doubts, in: whole, outcome: &outcome).entries
    }

    /// The same for each phrase among the meanings that Moby says otherwise than its words are said
    /// alone (REQ-REV-7, D-466): *new man*, NOO MAHN, which stands behind the surname *Newman*.
    ///
    /// - Parameters:
    ///   - entries: The spelling's entries.
    ///   - key: Its search key.
    ///   - outcome: What to count and list in.
    /// - Returns: The entries.
    private func phrases(in entries: [Entry], key: String, outcome: inout ReviewOutcome) -> [Entry]
    {
        guard entries.contains(where: { !phraseWords.usualSounds(of: $0).isEmpty }) else {
            return entries
        }
        let whole = spelling(key: key, entries: entries, round: .first)
        var doubts: [SettledDoubt] = []
        for index in whole.cards.shown {
            let alone = spelling(key: key, entries: [entries[index]], round: .heard)
            guard !alone.usualSounds.isEmpty else {
                continue
            }
            if !inputs.answers.covers(alone.question) {
                Self.ask(about: alone, in: &outcome)
            } else if let answer = inputs.answers.answer(to: alone.question) {
                doubts += settled(index, of: whole, by: answer, outcome: &outcome)
            }
        }
        return doubts.isEmpty
            ? entries : make([], settling: doubts, in: whole, outcome: &outcome).entries
    }

    /// What becomes of the first sound of one meaning, by how a reviewer says it who was not shown
    /// ours (REQ-REV-15).
    ///
    /// - Parameters:
    ///   - index: The meaning's entry, by its place among the spelling's entries.
    ///   - spelling: The spelling.
    ///   - answer: The reviewer's answer.
    ///   - outcome: What to count and list in.
    /// - Returns: The sound with what became of it; none where the reviewer says the same.
    private func settled(
        _ index: Int,
        of spelling: ReviewSpelling,
        by answer: SpellingAnswer,
        outcome: inout ReviewOutcome
    ) -> [SettledDoubt] {
        let group = spelling.group
        let alone = self.spelling(key: group.key, entries: [group.entries[index]], round: .heard)
        return settled(alone.heard(by: answer), of: alone, outcome: &outcome)
            .map { $0.moved(to: group.places[index]) }
    }

    /// Makes the changes of a spelling that the second reviewer agrees with, and lists those to
    /// ask about (REQ-REV-10, REQ-REV-15): those of its answer, and those of an earlier one that
    /// this one says nothing of.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - answer: Its accepted answer.
    ///   - outcome: What to count and list in.
    /// - Returns: The spelling with the changes.
    private func change(
        _ spelling: ReviewSpelling, by answer: SpellingAnswer, outcome: inout ReviewOutcome
    ) -> ReviewApplication {
        let before = asked(before: spelling)
        let earlier = before.flatMap { inputs.answers.answer(to: $0.question) }
        var doubts = replaced(in: before, by: earlier, given: outcome)
        let heard = Set(doubts.map(\.doubt.place))
        let isOpen = { (doubt: SoundDoubt) in !heard.contains(doubt.place) }
        var answer = answer
        answer.sounds = answer.sounds.filter { place, _ in Int(place).map(heard.contains) != true }
        var changes = agreed(on: spelling, by: answer, outcome: &outcome)
        let own = spelling.doubts(by: answer).filter(isOpen)
        doubts += settled(own, of: spelling, outcome: &outcome)
        if let before, let rest = earlier?.rest(after: answer) {
            changes += agreed(on: before, by: rest, outcome: &outcome)
            let others = before.doubts(by: rest).filter(isOpen)
            doubts += settled(others, of: before, outcome: &outcome)
        }
        var application = make(changes, settling: doubts, in: spelling, outcome: &outcome)
        if application.hasAddition, spelling.order(by: answer).isEmpty {
            application.putGeneralFirst()
        }
        return application
    }

    /// The sounds that two reviewers replaced in the meaning whose spelling headed the earlier
    /// line; of how that meaning is said the later line, which another spelling heads, tells less
    /// (REQ-REV-5): *old man* is not said as the surname *Oldman* is.
    ///
    /// Nothing is asked about the earlier line any more: what nobody settled then, the later one
    /// says.
    ///
    /// - Parameters:
    ///   - before: The spelling as it was asked about before, if it was.
    ///   - earlier: The answer.
    ///   - outcome: What the review has counted and listed so far, which stays as it is.
    /// - Returns: The sounds with what became of them.
    private func replaced(
        in before: ReviewSpelling?, by earlier: SpellingAnswer?, given outcome: ReviewOutcome
    ) -> [SettledDoubt] {
        guard let before, let earlier else {
            return []
        }
        let headed = Set(before.question.meanings.filter(\.spelling.isEmpty).map(\.place))
        let own = before.doubts(by: earlier).filter { headed.contains($0.place) }
        var unused = outcome
        return settled(own, of: before, outcome: &unused).filter { doubt in
            if case .replacement = doubt.change { true } else { false }
        }
    }

    /// The spelling as its line was headed before, by *re-sign* and not by *resign* (REQ-REV-5,
    /// D-457): what an answer says of the first meaning there does not hold here, but what it says
    /// of how each meaning is said does.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The same entries with the earlier question, or nil when it is today's.
    private func asked(before spelling: ReviewSpelling) -> ReviewSpelling? {
        let group = spelling.group
        guard spelling.round == .first, spelling.question.fingerprint != group.fingerprint else {
            return nil
        }
        return self.spelling(key: group.key, entries: group.entries, round: .earlier)
    }

    /// The changes that an answer proposes and a second reviewer agrees with; those that no second
    /// one has seen are listed (REQ-REV-10).
    ///
    /// - Parameters:
    ///   - spelling: The spelling as the answer saw it.
    ///   - answer: The answer.
    ///   - outcome: What to count and list in.
    /// - Returns: The changes, but for those of a doubtful pronunciation.
    private func agreed(
        on spelling: ReviewSpelling, by answer: SpellingAnswer, outcome: inout ReviewOutcome
    ) -> [ReviewChange] {
        var changes: [ReviewChange] = []
        for proposed in spelling.changes(by: answer)
        where look(at: proposed, outcome: &outcome) == .agreed {
            changes.append(proposed.change)
        }
        return changes
    }

    /// Makes changes, counts them, and lists what became of the doubtful pronunciations.
    ///
    /// - Parameters:
    ///   - changes: The changes two reviewers agree on, but for those of a pronunciation.
    ///   - doubts: The doubtful pronunciations with theirs.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: The spelling with the changes.
    internal func make(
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
