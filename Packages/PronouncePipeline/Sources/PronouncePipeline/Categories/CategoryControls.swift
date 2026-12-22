import PronounceKit

/// Finds the lines whose kind is certain, to hide in the category chunks (REQ-CAT-6).
///
/// They are spellings with a Wikipedia entry named exactly so (*Alabama*, a place), popular words
/// that three source families give in small letters and nothing else, and Wikipedia's articles
/// whose infobox decides, but none on an everyday animal, plant, or material, which the
/// instructions call a word.
internal struct CategoryControls {
    /// The kinds an infobox decides that a topic's hidden line may have.
    private static let topicKinds: Set<EntryKind> = [
        .science, .medicine, .title, .language, .myth, .brand,
    ]

    /// The kinds whose articles may be on an everyday thing (REQ-CAT-6).
    private static let everydayKinds: Set<EntryKind> = [.science, .medicine]

    /// Wiktionary's small-letter headwords, by merge key.
    internal let ordinaryWords: Set<ExactText>

    /// The most popular search keys (P-CAT-1).
    internal let popular: Set<String>

    /// The entries as the importers gave them: a kind the AI pass gave is not certain (D-423).
    internal let imported: Set<EntryID>

    /// The lines.
    ///
    /// - Parameter outcome: What the category step made.
    /// - Returns: The lines, in code-point order of their keys and contexts.
    internal func lines(from outcome: CategoryOutcome) -> [CategoryControl] {
        var groups: [ExactText: [EntryDraft]] = [:]
        for draft in outcome.drafts {
            groups[ExactText(draft.entryID.mergeKey), default: []].append(draft)
        }
        var lines: [CategoryControl] = []
        for (key, drafts) in groups {
            lines += drafts.compactMap { topic($0, key: key) }
            if let line = spelling(drafts, key: key) {
                lines.append(line)
            }
        }
        return lines.sorted { first, second in
            first.question.key == second.question.key
                ? first.question.context.precedesInCodePoints(second.question.context)
                : first.question.key.precedesInCodePoints(second.question.key)
        }
    }

    /// The line of a Wikipedia article whose infobox decides its kind.
    ///
    /// - Parameters:
    ///   - draft: The entry.
    ///   - key: Its merge key.
    /// - Returns: The line, or nil.
    private func topic(_ draft: EntryDraft, key: ExactText) -> CategoryControl? {
        let entry = draft.entry
        guard Self.topicKinds.contains(entry.kind), !entry.context.isEmpty,
            imported.contains(draft.entryID),
            !(Self.everydayKinds.contains(entry.kind) && ordinaryWords.contains(key)),
            let detail = entry.detail, !entry.isDetailFromAI,
            draft.units.contains(where: { $0.source == PipelineConstants.wikipedia })
        else {
            return nil
        }
        return CategoryControl(
            question: CategoryQuestion(
                list: .topicEntries,
                key: key.text,
                spelling: entry.spelling,
                context: entry.context,
                sounds: draft.sounds.prefix(1).map(\.text),
                known: [detail],
                popularity: 0
            ),
            expected: entry.kind
        )
    }

    /// The line of a spelling whose kind is certain.
    ///
    /// - Parameters:
    ///   - drafts: The spelling's entries.
    ///   - key: Its merge key.
    /// - Returns: The line, or nil.
    private func spelling(_ drafts: [EntryDraft], key: ExactText) -> CategoryControl? {
        guard drafts.count == 1 || drafts.allSatisfy({ $0.entryID.kind != .word }) else {
            return nil
        }
        let named = drafts.filter { draft in
            !draft.entry.isPlain && imported.contains(draft.entryID)
                && ExactText(draft.entry.context) == ExactText(draft.entry.spelling)
                && draft.units.contains { $0.source == PipelineConstants.wikipedia }
        }
        let expected: EntryKind
        if let only = named.first, named.count == 1, only.entryID.kind != .person {
            expected = only.entryID.kind
        } else if drafts.count == 1, isOrdinaryWord(drafts[0]) {
            expected = .word
        } else {
            return nil
        }
        let draft = named.first ?? drafts[0]
        return CategoryControl(
            question: CategoryQuestion(
                list: .spellings,
                key: key.text,
                spelling: draft.entry.spelling,
                context: "",
                sounds: draft.sounds.prefix(1).map(\.text),
                known: [],
                popularity: 0
            ),
            expected: expected
        )
    }

    /// Whether an entry is a popular word in small letters that three source families give.
    ///
    /// - Parameter draft: The entry.
    /// - Returns: True when it is.
    private func isOrdinaryWord(_ draft: EntryDraft) -> Bool {
        let aware = draft.units.filter(\.profile.isCaseAware).map(\.profile.family)
        return draft.entryID.kind == .word && !SpellingForm.hasCapital(draft.entry.spelling)
            && popular.contains(SpellingKeys.searchKey(draft.entry.spelling))
            && Set(aware).count >= PipelineConstants.hiddenWordFamilies
    }
}
