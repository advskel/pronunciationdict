import PronounceKit

/// A spelling as the review sees it: its entries, what the app shows of them, and what a line tells
/// of them (REQ-REV-5).
internal struct ReviewSpelling: Sendable {
    /// The entries.
    internal let group: ReviewGroup

    /// What the app shows.
    internal let cards: ReviewCards

    /// What a line tells.
    internal let question: OrderQuestion

    /// Which question about it is asked.
    internal let round: ReviewRound

    /// The ways to say it with its words as they are said alone, where Moby says one otherwise
    /// (D-466).
    internal let usualSounds: [AmericanIPA]

    /// The list that asks about it.
    internal var list: ReviewList { cards.isOrdered && !round.isOfOneMeaning ? .order : .say }

    /// The spelling's first sound today: that of its first meaning.
    internal var firstSound: Pronunciation? {
        cards.shown.first.flatMap { group.entries[$0].firstSound }
    }

    /// The places of the entries that no card shows, since another entry says the same.
    internal var hidden: [Int] {
        group.entries.indices.filter { !cards.shown.contains($0) }.map { group.places[$0] }
    }

    /// The order that an answer gives the meanings a card shows: one it names that no card shows
    /// any more, since another says the same, has no place among them (D-464).
    ///
    /// - Parameter answer: The answer.
    /// - Returns: Their places, the first meaning first.
    internal func order(by answer: SpellingAnswer) -> [Int] {
        let shown = cards.shown.map { group.places[$0] }
        return answer.order.filter(shown.contains)
    }

    /// The order that an answer finds right as the cards showed it, where they no longer do by
    /// themselves (D-521): a name that only the AI gives stood first for being spelled as the
    /// query, and now does only where the entries say so.
    ///
    /// No second reviewer is needed, since it is no change of what was shown.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The order to put the entries in, or nil where the cards still show it so.
    internal func confirmedOrder(by answer: SpellingAnswer) -> ReviewChange? {
        let named = order(by: answer)
        let shown = cards.shown.map { group.places[$0] }
        guard let first = named.first.flatMap({ group.places.firstIndex(of: $0) }),
            Array(shown.prefix(named.count)) == named, group.entries[first].isNameFromAIAlone,
            group.entries.first?.kind != .name
        else {
            return nil
        }
        return .order(named)
    }

    /// The changes an accepted answer asks for, each with its question (REQ-REV-10).
    ///
    /// - Parameter answer: The answer about these entries.
    /// - Returns: The changes; none for what is so already.
    internal func changes(by answer: SpellingAnswer) -> [ProposedChange] {
        let versions = ReviewVersions(question: question, list: list)
        // Two meanings that are each said to be none are two questions (REQ-REV-10).
        let isOneOfSeveral = answer.fixes.count(where: \.isGone) > 1
        var changes: [ProposedChange] = []
        for fix in answer.fixes {
            if let meaning = question.meaning(at: fix.meaning) {
                changes.append(
                    ProposedChange(
                        change: .fix(fix),
                        proposal: versions.fix(fix, of: meaning, isOneOfSeveral: isOneOfSeveral)
                    ))
            }
        }
        changes += sounds(by: answer, versions: versions)
        for meaning in question.meanings {
            if let text = answer.uses[String(meaning.place)] {
                changes.append(
                    ProposedChange(
                        change: .explainer(place: meaning.place, text: text),
                        proposal: versions.explainer(text, of: meaning)))
            }
        }
        changes += answer.additions.map { addition in
            ProposedChange(change: .addition(addition), proposal: versions.addition(addition))
        }
        return changes + order(by: answer, versions: versions)
    }

    /// The sounds an answer puts first (REQ-REV-12), behind those that the override list gives,
    /// which stay where they are.
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - versions: What words the questions.
    /// - Returns: The changes.
    private func sounds(by answer: SpellingAnswer, versions: ReviewVersions) -> [ProposedChange] {
        question.meanings.compactMap { meaning in
            guard let chosen = answer.sounds[String(meaning.place)],
                let index = group.places.firstIndex(of: meaning.place)
            else {
                return nil
            }
            let checked = group.entries[index].pronunciations
                .filter { $0.sources.contains(.override) }
            let isChecked = { (sound: String) in checked.contains { $0.isSound(sound) } }
            let today = cards.soundsOf[index].map { cards.sounds[$0] }.first { !isChecked($0) }
            guard let today, today != chosen, !isChecked(chosen) else {
                return nil
            }
            return ProposedChange(
                change: .sound(place: meaning.place, ipa: chosen),
                proposal: versions.sound(meaning, today: today, proposed: chosen))
        }
    }

    /// The order an answer gives, unless the meanings it names stand first today, in that order
    /// (REQ-REV-10, REQ-REV-12): *frey* names Glenn Frey after the surname, so Casey Frey, whom it
    /// does not name, may not stand between them.
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - versions: What puts the change in words.
    /// - Returns: The change, or none.
    private func order(by answer: SpellingAnswer, versions: ReviewVersions) -> [ProposedChange] {
        let today = cards.shown.map { group.places[$0] }
        let named = order(by: answer)
        guard Array(today.prefix(named.count)) != named else {
            return []
        }
        return [
            ProposedChange(
                change: .order(named),
                proposal: versions.order(
                    today: Array(today.prefix(named.count)), proposed: named))
        ]
    }
}
