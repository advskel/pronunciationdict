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

    /// The list that asks about it.
    internal var list: ReviewList { cards.isOrdered ? .order : .say }

    /// The spelling's first sound today: that of its first meaning.
    internal var firstSound: Pronunciation? {
        cards.shown.first.flatMap { index in
            group.entries[index].pronunciations.first(where: \.language.isAmericanEnglish)
        }
    }

    /// The changes an accepted answer asks for, each with its question (REQ-REV-10).
    ///
    /// - Parameter answer: The answer about these entries.
    /// - Returns: The changes; none for what is so already.
    internal func changes(by answer: SpellingAnswer) -> [ProposedChange] {
        let versions = ReviewVersions(question: question, list: list)
        var changes: [ProposedChange] = []
        for fix in answer.fixes {
            if let meaning = question.meaning(at: fix.meaning) {
                changes.append(
                    ProposedChange(
                        change: .fix(fix), proposal: versions.fix(fix, of: meaning)))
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

    /// The sounds an answer puts first (REQ-REV-12), but for a meaning whose first sound the
    /// override list gives, which stays.
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - versions: What words the questions.
    /// - Returns: The changes.
    private func sounds(by answer: SpellingAnswer, versions: ReviewVersions) -> [ProposedChange] {
        question.meanings.compactMap { meaning in
            guard let chosen = answer.sounds[String(meaning.place)],
                let index = group.places.firstIndex(of: meaning.place),
                let today = cards.soundsOf[index].first.map({ cards.sounds[$0] }), today != chosen,
                group.entries[index].pronunciations.first?.sources.contains(.override) == false
            else {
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
        let named = answer.order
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
