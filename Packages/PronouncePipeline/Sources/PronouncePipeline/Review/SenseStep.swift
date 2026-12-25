import PronounceKit

/// The last step of the merge, which gives a word an entry for each use that is said its own way,
/// by the review's accepted answers (REQ-REV-4, D-430), and lists what is still to be asked
/// (REQ-REV-1).
internal struct SenseStep {
    /// The sounds and the usages of a word that was split.
    private struct SplitWord {
        /// Each sound's units, with the word's usages.
        let merged: [MergedPronunciation]
    }

    /// The accepted answers.
    internal let answers: SenseAnswers

    /// What Wiktionary's pages say of its headwords.
    internal let headwords: HeadwordMeanings

    /// The popularity of each search key.
    internal let popularity: [String: Int]

    /// The evaluation set (REQ-REV-2).
    internal let evaluation: [EvaluationItem]

    /// The name lists.
    internal let names: NameLists

    /// A word's pronunciations, joined, in its entry's order.
    ///
    /// - Parameter draft: The word.
    /// - Returns: The pronunciations with their units and tags.
    private static func merged(of draft: EntryDraft) -> [MergedPronunciation] {
        let joined = SoundGroups.grouping(draft.units).values.map(MergedPronunciation.init)
        // A native spelling without a sound is nothing to sort (REQ-ENT-10).
        return draft.entry.pronunciations.filter { !$0.ipa.isEmpty }.compactMap { pronunciation in
            joined.first { merged in
                merged.stored.pronunciation.ipa == pronunciation.ipa
                    && merged.stored.pronunciation.language == pronunciation.language
            }
        }
    }

    /// The question about a word.
    ///
    /// - Parameters:
    ///   - spelling: The word.
    ///   - merged: Its pronunciations.
    ///   - popularity: Its popularity.
    /// - Returns: The question.
    private static func question(
        about spelling: String, _ merged: [MergedPronunciation], popularity: Int
    ) -> SenseQuestion {
        let sounds = merged.map { joined in
            let pronunciation = joined.stored.pronunciation
            let tags = joined.tags.filter(\.isInSense).map(\.code)
            let usages = joined.tags.compactMap { tag in
                if case .usage(let text) = tag { text } else { nil }
            }
            return SenseQuestionSound(
                ipa: pronunciation.ipa,
                lang: joined.isAmerican ? nil : pronunciation.language.code,
                tags: tags,
                usages: usages
            )
        }
        return SenseQuestion(spelling: spelling, sounds: sounds, popularity: popularity)
    }

    /// Splits the words the answers split, and lists the questions and the hidden lines.
    ///
    /// - Parameter drafts: The entries, which it changes.
    /// - Returns: What it did, and what is to be asked.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func apply(to drafts: inout [EntryDraft]) throws(PipelineError) -> SenseOutcome {
        var outcome = SenseOutcome()
        var items: [ExactText: EvaluationItem] = [:]
        for item in evaluation where item.category == .sameSpelling {
            items[ExactText(item.record.spelling)] = item
        }
        var splitWords: [ExactText: SplitWord] = [:]
        var made: [EntryDraft] = []
        made.reserveCapacity(drafts.count)
        for draft in drafts {
            guard draft.entryID.kind == .word, draft.entryID.context.isEmpty,
                draft.sounds.count > 1
            else {
                made.append(draft)
                continue
            }
            let spelling = draft.entry.spelling
            let merged = Self.merged(of: draft)
            let question = Self.question(
                about: spelling,
                merged,
                popularity: popularity[SpellingKeys.searchKey(spelling)] ?? 1
            )
            outcome.controls += control(for: question, item: items[ExactText(spelling)])
            guard let answer = answers.answer(for: spelling) else {
                outcome.questions += isAsked(question) ? [question] : []
                made.append(draft)
                continue
            }
            let entries = try entries(of: draft, merged: merged, by: answer, outcome: &outcome)
            if entries.count > 1 {
                splitWords[ExactText(draft.entryID.mergeKey)] = SplitWord(merged: merged)
            }
            made += entries
        }
        try dropHints(of: splitWords, from: &made)
        outcome.questions.sort { first, second in
            first.popularity == second.popularity
                ? first.spelling.precedesInCodePoints(second.spelling)
                : first.popularity > second.popularity
        }
        outcome.controls.sort { first, second in
            first.question.spelling.precedesInCodePoints(second.question.spelling)
        }
        drafts = made
        return outcome
    }

    /// Whether a word is asked about (REQ-REV-1).
    ///
    /// - Parameter question: The question.
    /// - Returns: True when its labels differ or it has a usage; or when two of its sounds
    ///   differ in more than their weak vowels, and it is popular and Wiktionary gives it
    ///   several meanings, or two of its etymologies have sounds of their own.
    private func isAsked(_ question: SenseQuestion) -> Bool {
        let american = question.sounds.filter { $0.lang == nil }
        let labels = Set(american.map(\.tags).filter { !$0.isEmpty }.map(Set.init))
        guard labels.count <= 1, american.allSatisfy(\.usages.isEmpty) else {
            return true
        }
        let isPopular = question.popularity >= PipelineConstants.reviewedPopularity
        guard
            (isPopular && headwords.several.contains(question.spelling))
                || headwords.saidByOrigin.contains(question.spelling)
        else {
            return false
        }
        let sounds = american.compactMap { try? AmericanIPA($0.ipa) }
        return sounds.contains { sound in
            sounds.contains { !$0.isNearlySame(as: sound) }
        }
    }

    /// The hidden line a word can be, if its answer is certain (REQ-REV-2).
    ///
    /// - Parameters:
    ///   - question: The question.
    ///   - item: The evaluation set's item of the word, if any.
    /// - Returns: The line, or none.
    private func control(for question: SenseQuestion, item: EvaluationItem?) -> [SenseControl] {
        if let item {
            return SenseControl.split(question, by: item).map { [$0] } ?? []
        }
        let isVariants =
            headwords.single.contains(question.spelling)
            && question.popularity >= PipelineConstants.reviewedPopularity
            && !SpellingForm.hasCapital(question.spelling)
            && question.sounds.allSatisfy { $0.lang == nil && $0.usages.isEmpty }
            && Set(question.sounds.map(\.tags).filter { !$0.isEmpty }).count <= 1
        return isVariants ? [SenseControl(question: question, isHidden: true, expected: [])] : []
    }

    /// The entries of a word by its answer (REQ-REV-4).
    ///
    /// - Parameters:
    ///   - draft: The word.
    ///   - merged: Its pronunciations.
    ///   - answer: The answer.
    ///   - outcome: What to count in.
    /// - Returns: One entry for each group, or the word itself.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private func entries(
        of draft: EntryDraft,
        merged: [MergedPronunciation],
        by answer: SenseAnswer,
        outcome: inout SenseOutcome
    ) throws(PipelineError) -> [EntryDraft] {
        var groups: [(group: SenseGroup, places: [Int])] = []
        for group in answer.groups {
            let places = group.sounds.compactMap { sound in
                merged.firstIndex { sound.isSame(as: $0) }
            }
            outcome.staleSounds += group.sounds.count - places.count
            if places.contains(where: { merged[$0].isAmerican }) {
                groups.append((group, places))
            }
        }
        guard groups.count > 1 else {
            outcome.whole += 1
            var whole = draft
            whole.review = ReviewedWord()
            try whole.rebuild(names: names)
            return [whole]
        }
        outcome.split += 1
        let known = Set(groups.flatMap(\.places))
        groups[0].places += merged.indices.filter { !known.contains($0) }
        // An article is about a thing, so its description goes to a noun: *a* the letter.
        let isNoun = { (group: SenseGroup) in group.parts.contains(PronunciationTag.noun.code) }
        let described =
            groups.firstIndex { $0.places.contains(0) && isNoun($0.group) }
            ?? groups.firstIndex { $0.places.contains(0) } ?? 0
        var made: [EntryDraft] = []
        for (place, (group, places)) in groups.enumerated() {
            var entry = draft
            entry.units = Set(places).sorted().flatMap { merged[$0].units }
            entry.spelling = draft.entry.spelling
            entry.articleDetail = place == described ? draft.articleDetail : nil
            entry.aiDetail = place == described ? draft.aiDetail : nil
            entry.review = ReviewedWord(
                sense: group.parts.compactMap(PronunciationTag.init(code:)),
                hint: group.hint,
                firstSound: places.first { merged[$0].isAmerican }
                    .flatMap { merged[$0].stored.identity.americanForm },
                place: place
            )
            try entry.rebuild(names: names)
            made.append(entry)
        }
        return made
    }

    /// Takes from an entry of another kind a usage that a split word of its spelling has on the
    /// same sound: the surname *Bass* is no fish (REQ-REV-4).
    ///
    /// - Parameters:
    ///   - words: The split words, by merge key.
    ///   - drafts: The entries, which it changes.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private func dropHints(of words: [ExactText: SplitWord], from drafts: inout [EntryDraft])
        throws(PipelineError)
    {
        for index in drafts.indices where drafts[index].entryID.kind != .word {
            guard let word = words[ExactText(drafts[index].entryID.mergeKey)] else {
                continue
            }
            let units = drafts[index].units.map { unit in
                let tags = word.merged.filter { joined in
                    joined.units.contains { other in
                        other.identity.americanForm.map(unit.isSame(as:)) == true
                    }
                }
                .flatMap(\.tags)
                return unit.without(tags)
            }
            drafts[index].units = units
            try drafts[index].rebuild(names: names)
        }
    }
}
