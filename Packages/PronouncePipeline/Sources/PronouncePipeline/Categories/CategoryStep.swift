import PronounceKit

/// The end of the merge, which gives every entry its kind (REQ-CAT, D-399): from the sources'
/// own facts, from the list an AI answer was made for, and from the accepted answers of the
/// category pass.
internal struct CategoryStep {
    /// The accepted answers.
    internal let answers: CategoryAnswers

    /// What is known beyond the entries.
    internal let evidence: CategoryEvidence

    /// The name lists.
    internal let names: NameLists

    /// The popularity of each search key, before the step, which does not change it (D-398).
    internal let popularity: [String: Int]

    /// The search keys asked about whatever their kind (P-CAT-1).
    internal let popular: Set<String>

    /// The word frequency ranks, by search key (D-115): a frequent word that is only a `name`
    /// is asked about too (P-CAT-1).
    internal let wordRanks: [String: Int]

    /// The sounds of some entries, each once, plain entries' first.
    ///
    /// - Parameter drafts: The entries.
    /// - Returns: The sounds' texts, in order.
    private static func sounds(of drafts: [EntryDraft]) -> [String] {
        let ordered = drafts.filter(\.entry.isPlain) + drafts.filter { !$0.entry.isPlain }
        var sounds: [AmericanIPA] = []
        for sound in ordered.flatMap(\.sounds)
        where sounds.count < PipelineConstants.questionSounds
            && !sounds.contains(where: { $0.isSameSound(as: sound) })
        {
            sounds.append(sound)
        }
        return sounds.map(\.text)
    }

    /// An entry as a question names it: its kind, its context, and its detail.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The text, such as "place: Lima, Ohio (City in Ohio)".
    private static func description(of entry: Entry) -> String {
        entry.kind.code + (entry.context.isEmpty ? "" : ": \(entry.context)")
            + (entry.detail.map { " (\($0))" } ?? "")
    }

    /// Whether an answer lacks a kind that a source decides for the very same spelling
    /// (REQ-CAT-8).
    ///
    /// - Parameters:
    ///   - drafts: The spelling's entries, before the step.
    ///   - answer: The answer.
    /// - Returns: True when an entry other than a `person` or a `topic` whose context is its
    ///   spelling has a kind that no meaning has.
    private static func isMissingKind(of drafts: [EntryDraft], from answer: SpellingCategories)
        -> Bool
    {
        drafts.map(\.entry).contains { entry in
            entry.kind != .person && entry.kind != .topic
                && !entry.context.isEmpty && ExactText(entry.context) == ExactText(entry.spelling)
                && !answer.meanings.contains { $0.kind == entry.kind }
        }
    }

    /// The accepted answer for an entry asked as a topic (REQ-CAT-2).
    ///
    /// - Parameter entry: The entry, as it is before the step.
    /// - Returns: The answer, or nil for an entry that is no topic or that has none.
    private func answer(for entry: Entry) -> TopicCategory? {
        entry.kind == .topic || entry.kind == .fiction
            ? answers.topic(TopicID(spelling: entry.spelling, context: entry.context)) : nil
    }

    /// Gives every entry its kind.
    ///
    /// - Parameter drafts: The entries, in any order.
    /// - Returns: The entries with their kinds, and what is still to be asked.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func apply(to drafts: [EntryDraft]) throws(PipelineError) -> CategoryOutcome {
        var groups: [ExactText: [EntryDraft]] = [:]
        for draft in drafts {
            groups[ExactText(draft.entryID.mergeKey), default: []].append(draft)
        }
        var outcome = CategoryOutcome()
        outcome.drafts.reserveCapacity(drafts.count)
        for (key, members) in groups {
            outcome.questions += questions(about: members, key: key)
            outcome.counts.topics += members.count { answer(for: $0.entry) != nil }
            var group = CategoryGroup(key: key.text, drafts: members, names: names)
            try group.answerTopics(answers)
            if let list = evidence.lists[key] {
                try group.take(list)
            }
            if let brand = evidence.possessiveBrands[key] {
                try group.take(brand)
            }
            if let answer = answers.spelling(key.text) {
                let isFiction = evidence.fictionAnswers.contains(key)
                try group.apply(answer, isFictionAnswer: isFiction)
                outcome.mainSounds[key] = group.mainSound
                outcome.counts.spellings += 1
                outcome.counts.differing += Self.isMissingKind(of: members, from: answer) ? 1 : 0
            }
            try group.joinArticlesOnNouns()
            try group.joinTitled()
            if let name = evidence.fictionalNames[key] {
                try group.addFiction(name, series: answers.seriesName(of: name.series))
            }
            outcome.drafts += group.drafts
            outcome.kinds[key] = group.kinds
            outcome.counts.staleSounds += group.hasStaleSound ? 1 : 0
        }
        outcome.questions.sort { first, second in
            if first.popularity != second.popularity {
                return first.popularity > second.popularity
            }
            return first.key == second.key
                ? first.context.precedesInCodePoints(second.context)
                : first.key.precedesInCodePoints(second.key)
        }
        return outcome
    }

    /// What is to be asked about the entries of one merge key (REQ-CAT-3).
    ///
    /// - Parameters:
    ///   - drafts: The entries, before any answer.
    ///   - key: The merge key.
    /// - Returns: The questions no accepted answer covers.
    private func questions(about drafts: [EntryDraft], key: ExactText) -> [CategoryQuestion] {
        let searchKey = drafts.first.map { SpellingKeys.searchKey($0.entry.spelling) } ?? ""
        let figure = popularity[searchKey] ?? 1
        var questions: [CategoryQuestion] = []
        for draft in drafts where isAskedAsTopic(draft) {
            let entry = draft.entry
            let topic = TopicID(spelling: entry.spelling, context: entry.context)
            if answers.topic(topic) == nil {
                questions.append(
                    CategoryQuestion(
                        list: .topicEntries,
                        key: key.text,
                        spelling: entry.spelling,
                        context: entry.context,
                        sounds: Array(Self.sounds(of: [draft]).prefix(1)),
                        known: entry.detail.map { [$0] } ?? [],
                        popularity: figure
                    ))
            }
        }
        if isAsked(drafts, key: key, searchKey: searchKey),
            answers.spelling(key.text) == nil
        {
            let plain = drafts.filter(\.entry.isPlain)
            let known = EntryPlace.inOrder(drafts)
                .map(\.entry)
                .filter { !($0.isPlain && $0.kind == .word) }
            let isOrdinary = evidence.ordinaryWords.contains(key)
            questions.append(
                CategoryQuestion(
                    list: .spellings,
                    key: key.text,
                    spelling: (plain.first ?? drafts[0]).entry.spelling,
                    context: "",
                    sounds: Self.sounds(of: drafts),
                    known: (isOrdinary ? [EntryKind.word.code] : [])
                        + known
                        .prefix(PipelineConstants.questionEntries)
                        .map(Self.description),
                    popularity: figure
                ))
        }
        return questions
    }

    /// Whether an entry is asked about as a topic: a `topic` with its context, or a fictional
    /// entry of a source that does not say its series; none of the override list, whose kind no
    /// answer changes (REQ-CAT-3).
    ///
    /// - Parameter draft: The entry.
    /// - Returns: True when it is.
    private func isAskedAsTopic(_ draft: EntryDraft) -> Bool {
        let entry = draft.entry
        return !draft.isOverridden
            && (entry.kind == .topic || (entry.kind == .fiction && !draft.isGeneratedOnly))
    }

    /// Whether a spelling is asked about (REQ-CAT-3): a possessive is not, which names nothing
    /// of its own.
    ///
    /// - Parameters:
    ///   - drafts: Its entries.
    ///   - key: Its merge key.
    ///   - searchKey: Its search key.
    /// - Returns: True when it is.
    private func isAsked(_ drafts: [EntryDraft], key: ExactText, searchKey: String) -> Bool {
        guard evidence.possessiveBrands[key] == nil else {
            return false
        }
        let plain = drafts.filter { $0.entry.isPlain && !$0.entry.isBarePossessive }
        // P-CAT-1: *Germany* and *areas* are surnames to the Census, and nothing else to the
        // sources, which hides what most people mean by them.
        let isFrequent =
            (wordRanks[searchKey] ?? Int.max) <= PipelineConstants.frequentWordsConsidered
        if !plain.isEmpty,
            popular.contains(searchKey)
                || (isFrequent && plain.allSatisfy { $0.entryID.kind == .name })
        {
            return true
        }
        return plain.contains { draft in
            switch draft.entryID.kind {
            case .word:
                draft.isGeneratedOnly
                    ? evidence.lists[key] == nil
                    : SpellingForm.hasCapital(draft.entry.spelling)
                        || (!draft.units.contains(where: \.profile.isCaseAware)
                            && !evidence.ordinaryWords.contains(key))

            case .name:
                draft.isGeneratedOnly && evidence.fictionAnswers.contains(key)

            default:
                false
            }
        }
    }
}
