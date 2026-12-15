import PronounceKit

/// Makes one entry from the pronunciations that joined it (REQ-MRG-2 to -9).
internal enum EntryBuilder {
    /// The pronoun that is always written with its capital (D-146).
    private static let pronounCapital = "I"

    /// The fewest letters a spelling in capitals only has, for D-146.
    private static let shortestCapitals = 2

    /// Makes the entry.
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - units: The pronunciations that joined it, at least one.
    ///   - names: The name lists, for a `name`'s detail (REQ-ENT-6).
    /// - Returns: The entry.
    /// - Throws: `PipelineError.mergeFailed` when the entry breaks a rule of `04` §1.
    internal static func entry(
        entryID: EntryID, units: [MergeUnit], names: NameLists
    ) throws(PipelineError) -> Entry {
        let groups = Dictionary(grouping: units, by: \.identity)
        let merged = groups.values.map(MergedPronunciation.init).sorted(
            by: MergedPronunciation.precedes)
        let labels = labels(of: merged)
        let spelling = spelling(of: entryID, units: units, merged: merged)
        let detail =
            detail(of: units) ?? (entryID.kind == .name ? names.ranks(of: spelling)?.detail : nil)
        // D-147: parts of speech are noted only beside another American pronunciation.
        let keepsPartsOfSpeech = merged.filter(\.isAmerican).count > 1
        do {
            let pronunciations = try zip(merged, labels).map { pair throws(EntryError) in
                try pair.0.pronunciation(label: pair.1, keepsPartsOfSpeech: keepsPartsOfSpeech)
            }
            return try Entry(
                spelling: spelling,
                kind: entryID.kind,
                pronunciations: pronunciations,
                context: entryID.context,
                detail: detail
            )
        } catch {
            throw .mergeFailed(spelling: spelling, reason: "\(error)")
        }
    }

    /// The label of each pronunciation, in order (REQ-MRG-4, D-111, D-114).
    ///
    /// A label a source set wins; then `ai` for the AI answers alone; then, beside an
    /// original-language pronunciation, `american`; otherwise the first pronunciation without a
    /// label is `common` and the rest `also`.
    ///
    /// - Parameter merged: The pronunciations, in order.
    /// - Returns: Their labels.
    internal static func labels(of merged: [MergedPronunciation]) -> [PronunciationLabel] {
        let hasOriginal = merged.contains { !$0.isAmerican }
        var commonGiven = false
        return merged.map { pronunciation in
            if let label = pronunciation.sourceLabel {
                return label
            }
            if !pronunciation.isAmerican {
                return .original
            }
            if pronunciation.isOnlyGenerated {
                return .aiAnswer
            }
            if hasOriginal {
                return .american
            }
            defer { commonGiven = true }
            return commonGiven ? .also : .common
        }
    }

    /// The entry's spelling (REQ-MRG-8, D-106, D-107).
    ///
    /// It comes from the highest-ranked case-aware source, or with none from the highest-ranked
    /// source, where a `name` is capitalized. Of that source's spellings: the one with fewer
    /// capitals, then the one given with the first pronunciation, then the first in code-point
    /// order. Spellings are told apart as exact text, so the choice does not depend on which
    /// arrived first (R1-47).
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - units: The pronunciations that joined it.
    ///   - merged: The joined pronunciations, in order.
    /// - Returns: The spelling.
    internal static func spelling(
        of entryID: EntryID, units: [MergeUnit], merged: [MergedPronunciation]
    ) -> String {
        let caseAware = units.filter(\.profile.isCaseAware)
        let pool = caseAware.isEmpty ? units : caseAware
        let bestRank = pool.map(\.profile.rank).min() ?? 0
        let spellings = { (units: [MergeUnit]) in
            Set(units.filter { $0.profile.rank == bestRank }.map { ExactText($0.spelling) })
        }
        let first = spellings(merged.first?.units ?? [])
        let candidates = spellings(pool)
        if let evident = evidentCapitals(
            among: candidates, caseAware: caseAware, bestRank: bestRank)
        {
            return evident
        }
        if candidates.contains(ExactText(pronounCapital)),
            candidates.contains(ExactText(pronounCapital.lowercased()))
        {
            // D-146: of I and i, I.
            return pronounCapital
        }
        let chosen =
            candidates.min { lhs, rhs in
                let capitals = (capitalCount(lhs.text), capitalCount(rhs.text))
                if capitals.0 != capitals.1 {
                    return capitals.0 < capitals.1
                }
                let inFirst = (first.contains(lhs), first.contains(rhs))
                if inFirst.0 != inFirst.1 {
                    return inFirst.0
                }
                return lhs.text.precedesInCodePoints(rhs.text)
            }?.text ?? ""
        return caseAware.isEmpty && entryID.kind == .name
            ? NameCapitals.capitalized(chosen) : chosen
    }

    /// The entry's detail from its sources: the highest-ranked source that has one, and of its
    /// details the first in code-point order (REQ-MRG-8, D-136).
    ///
    /// - Parameter units: The pronunciations that joined it.
    /// - Returns: The detail, or nil when no source gives one.
    internal static func detail(of units: [MergeUnit]) -> String? {
        let given = units.compactMap { unit in unit.detail.map { (unit.profile.rank, $0) } }
        let bestRank = given.map(\.0).min()
        return given.filter { $0.0 == bestRank }.map(\.1).min { $0.precedesInCodePoints($1) }
    }

    /// The spelling in capitals only that the entry's other case-aware sources give, and none of
    /// the best source's other spellings, when there is one (REQ-MRG-8, D-146): *NASA* over
    /// *nasa* when Wiktionary gives only *NASA*.
    ///
    /// - Parameters:
    ///   - candidates: The best case-aware source.s spellings.
    ///   - caseAware: The pronunciations from case-aware sources.
    ///   - bestRank: The best case-aware source.s rank.
    /// - Returns: The spelling, or nil when none qualifies.
    private static func evidentCapitals(
        among candidates: Set<ExactText>, caseAware: [MergeUnit], bestRank: Int
    ) -> String? {
        guard candidates.count > 1 else {
            return nil
        }
        let others = Set(
            caseAware.filter { $0.profile.rank != bestRank }.map { ExactText($0.spelling) })
        let evident = candidates.filter { candidate in
            isCapitalsOnly(candidate.text) && others.contains(candidate)
                && others.isDisjoint(with: candidates.subtracting([candidate]))
        }
        return evident.map(\.text).min { $0.precedesInCodePoints($1) }
    }

    /// Whether a spelling is written in capitals only, with at least two letters (D-146).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True for *NASA*, false for *I* and *Nasa*.
    private static func isCapitalsOnly(_ spelling: String) -> Bool {
        let letters = spelling.filter(\.isLetter)
        return letters.count >= shortestCapitals && letters.allSatisfy(\.isUppercase)
    }

    /// How many capital letters a spelling has (D-106).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The count of its capital letters.
    private static func capitalCount(_ spelling: String) -> Int {
        spelling.filter(\.isUppercase).count
    }
}
