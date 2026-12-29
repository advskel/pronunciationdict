import Foundation
import PronounceKit

/// Makes one entry from the pronunciations that joined it (REQ-MRG-2 to -9).
internal enum EntryBuilder {
    /// The pronoun that is always written with its capital (D-146).
    private static let pronounCapital = "I"

    /// Makes the entry.
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - units: The pronunciations that joined it, at least one.
    ///   - names: The name lists, for a `name`'s detail (REQ-ENT-6).
    ///   - given: What the category step gives it.
    /// - Returns: The entry.
    /// - Throws: `PipelineError.mergeFailed` when the entry breaks a rule of `04` §1.
    internal static func entry(
        entryID: EntryID,
        units: [MergeUnit],
        names: NameLists,
        given: GivenTexts
    ) throws(PipelineError) -> Entry {
        // REQ-MRG-2, D-215: forms linked through each other join, so the test need not be
        // transitive.
        let groups = SoundGroups.grouping(units)
        // REQ-MRG-3, REQ-MRG-7; D-360 for an entry of AI answers alone.
        var merged = MergedPronunciation.ordered(
            groups.values.map(MergedPronunciation.init), hasContext: !entryID.context.isEmpty)
        given.review?.lead(&merged)
        // REQ-CAT-5, D-407: an article that joined behind gives no capitals and no description
        // but the one the category step keeps of it (D-415).
        let own = units.filter { !$0.isBehind }
        let telling = own.isEmpty ? units : own
        let chosen = given.spelling ?? spelling(of: entryID, units: telling, merged: merged)
        let spelling = entryID.kind == .name ? written(chosen, of: entryID, names: names) : chosen
        // REQ-MRG-13: the native forms, once the spelling they are told from is known.
        merged =
            merged.filter(\.isAmerican)
            + NativeForms(of: units, spelling: spelling, kind: entryID.kind, view: .review).merged
        let labels = labels(of: merged)
        let sourced =
            detail(of: telling)
            ?? (entryID.kind == .name ? names.ranks(of: spelling)?.detail : nil)
            ?? given.listDetail ?? given.articleDetail
        // D-147, D-229: parts of speech are noted only where they tell pronunciations apart.
        let tellApart = PronunciationNote.partsOfSpeechTellApart(
            merged.filter(\.isAmerican).map(\.tags))
        let noted: NotedTags =
            if let review = given.review {
                review.noted
            } else if entryID.kind == .word {
                tellApart ? .all : .withoutPartsOfSpeech
            } else {
                .withoutSense
            }
        do {
            let pronunciations = try zip(merged, labels).map { pair throws(EntryError) in
                try pair.0.pronunciation(label: pair.1, noted: noted)
            }
            return try Entry(
                spelling: spelling,
                kind: entryID.kind,
                pronunciations: pronunciations,
                context: entryID.context,
                // D-437: the hint, a source's own word, tells the meaning from the others.
                detail: given.review?.hint ?? sourced ?? given.aiDetail,
                isDetailFromAI: given.review?.hint == nil && sourced == nil
                    && given.aiDetail != nil,
                sense: given.review?.sense ?? []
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
        // A native spelling without its sound is no pronunciation to tell them from (REQ-MRG-13).
        let hasOriginal = merged.contains { form in
            !form.isAmerican && !form.stored.pronunciation.ipa.isEmpty
        }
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

    /// The entry's spelling (REQ-MRG-8, D-106, D-107, D-224).
    ///
    /// It comes from the highest-ranked case-aware source, or with none from the highest-ranked
    /// source, where a `name` is capitalized. Of that source's spellings: the one with fewer
    /// capitals, then the one given with the first pronunciation, then the one of the word's own
    /// language, then the first in code-point order. Spellings are told apart as exact text, so
    /// the choice does not depend on which arrived first (R1-47).
    ///
    /// A `name` starts with a capital (D-224). Of all its case-aware sources' spellings that
    /// start with one, it takes the one with the fewest capitals, whatever its source's rank, so
    /// *Elisa* from a lower-ranked source wins over *eLISA*; the rule above chooses among those
    /// with as few. When none starts with a capital, the first letter of the chosen one is made
    /// one (*Moon*).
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
        let first = merged.first?.units ?? []
        guard entryID.kind == .name else {
            return chosenSpelling(among: caseAware.isEmpty ? units : caseAware, first: first)
        }
        guard !caseAware.isEmpty else {
            // D-107: no case-aware source spells it, so its words get their capitals.
            let chosen = chosenSpelling(among: units, first: first)
            return capitalizingFirstLetter(NameCapitals.capitalized(chosen))
        }
        let capitalized = caseAware.filter { startsWithCapital($0.spelling) }
        guard !capitalized.isEmpty else {
            return capitalizingFirstLetter(chosenSpelling(among: caseAware, first: first))
        }
        // D-224: of all its sources' spellings that start with a capital, the fewest capitals.
        let fewest = capitalized.map { capitalCount($0.spelling) }.min() ?? 0
        return chosenSpelling(
            among: capitalized.filter { capitalCount($0.spelling) == fewest }, first: first)
    }

    /// A `name` as its sources write it, with every accent, which `written` can take off (D-455).
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - units: The pronunciations that joined it.
    ///   - given: The capitals the category step gives it, if any.
    /// - Returns: The spelling.
    internal static func ownSpelling(of entryID: EntryID, units: [MergeUnit], given: String?)
        -> String
    {
        let own = units.filter { !$0.isBehind }
        let telling = own.isEmpty ? units : own
        let groups = SoundGroups.grouping(units)
        let merged = MergedPronunciation.ordered(
            groups.values.map(MergedPronunciation.init), hasContext: !entryID.context.isEmpty)
        return capitalizingFirstLetter(
            given ?? spelling(of: entryID, units: telling, merged: merged))
    }

    /// A `name` as it is written (REQ-MRG-8): with a capital at its start, whatever gives it
    /// (D-224), and without an accent that the word frequency list never gives it (D-455), unless
    /// the accent sets it apart from the plain name (REQ-MRG-1).
    ///
    /// - Parameters:
    ///   - name: The spelling chosen.
    ///   - entryID: What makes it one entry.
    ///   - names: The name lists, with the common spellings.
    /// - Returns: The spelling.
    private static func written(_ name: String, of entryID: EntryID, names: NameLists) -> String {
        let capitalized = capitalizingFirstLetter(name)
        let plain = names.commonSpellings.plainForm(of: capitalized)
        return entryID.form.accents.isEmpty ? plain ?? capitalized : capitalized
    }

    /// Whether the `word` entry these pronunciations make is spelled without a capital letter
    /// (D-207).
    ///
    /// The number of capitals in the spelling does not depend on which pronunciation comes
    /// first, so it is known before pronunciations are joined.
    ///
    /// - Parameter units: The pronunciations of the records that join the entry.
    /// - Returns: True when the entry's spelling has no capital letter.
    internal static func isSpelledInSmallLetters(_ units: [MergeUnit]) -> Bool {
        let caseAware = units.filter(\.profile.isCaseAware)
        let spelling = chosenSpelling(among: caseAware.isEmpty ? units : caseAware, first: [])
        return !SpellingForm.hasCapital(spelling)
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

    /// The spelling the best-ranked source of some pronunciations gives (REQ-MRG-8, D-106,
    /// D-146).
    ///
    /// Of that source's spellings: one in capitals only that the other case-aware sources give
    /// while they give none of its others; of *I* and *i*, *I*; then the one with fewer
    /// capitals, then one given with the entry's first pronunciation, then, when each has
    /// an accent, the one of the word's own language (D-505), then the first in code-point
    /// order.
    ///
    /// - Parameters:
    ///   - pool: The pronunciations whose spellings are candidates.
    ///   - first: The pronunciations joined into the entry's first one.
    /// - Returns: The spelling, or no text for an empty pool.
    private static func chosenSpelling(among pool: [MergeUnit], first: [MergeUnit]) -> String {
        let bestRank = pool.map(\.profile.rank).min() ?? 0
        let spellings = { (units: [MergeUnit]) in
            Set(units.filter { $0.profile.rank == bestRank }.map { ExactText($0.spelling) })
        }
        let inFirst = spellings(first)
        let candidates = spellings(pool)
        let native = nativeSpellings(among: candidates, pool: pool, bestRank: bestRank)
        if let evident = evidentCapitals(
            among: candidates, caseAware: pool.filter(\.profile.isCaseAware), bestRank: bestRank)
        {
            return evident
        }
        if candidates.contains(ExactText(pronounCapital)),
            candidates.contains(ExactText(pronounCapital.lowercased()))
        {
            // D-146: of I and i, I.
            return pronounCapital
        }
        return candidates.min { lhs, rhs in
            let capitals = (capitalCount(lhs.text), capitalCount(rhs.text))
            if capitals.0 != capitals.1 {
                return capitals.0 < capitals.1
            }
            let given = (inFirst.contains(lhs), inFirst.contains(rhs))
            if given.0 != given.1 {
                return given.0
            }
            // D-505: *smørrebrød*, as Danish writes it, before *smörrebröd*.
            let own = (
                native.contains(ExactText(lhs.text.lowercased())),
                native.contains(ExactText(rhs.text.lowercased()))
            )
            if own.0 != own.1 {
                return own.0
            }
            return lhs.text.precedesInCodePoints(rhs.text)
        }?
        .text ?? ""
    }

    /// What the best source writes in the word's own language, in small letters, when each of its
    /// spellings has an accent or a special letter (REQ-MRG-8, D-505).
    ///
    /// With a plain spelling among them there is none, so *fiance* and *Sanchez* stay as they
    /// are: the review's answers are kept by spelling.
    ///
    /// - Parameters:
    ///   - candidates: The best source's spellings.
    ///   - pool: The pronunciations whose spellings are candidates.
    ///   - bestRank: The best source's rank.
    /// - Returns: The native spellings, or none.
    private static func nativeSpellings(
        among candidates: Set<ExactText>, pool: [MergeUnit], bestRank: Int
    ) -> Set<ExactText> {
        guard candidates.allSatisfy({ !SpellingForm.accents(of: $0.text).isEmpty }) else {
            return []
        }
        let written = pool.filter { $0.profile.rank == bestRank }
            .compactMap(\.pronunciation.written)
        return Set(written.map { ExactText($0.text.lowercased()) })
    }

    /// The spelling in capitals only that the entry's other case-aware sources give, and none of
    /// the best source's other spellings, when there is one (REQ-MRG-8, D-146): *NASA* over
    /// *nasa* when Wiktionary gives only *NASA*.
    ///
    /// - Parameters:
    ///   - candidates: The best case-aware source's spellings.
    ///   - caseAware: The pronunciations from case-aware sources.
    ///   - bestRank: The best case-aware source's rank.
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
            SpellingForm.isCapitalsOnly(candidate.text) && others.contains(candidate)
                && others.isDisjoint(with: candidates.subtracting([candidate]))
        }
        return evident.map(\.text).min { $0.precedesInCodePoints($1) }
    }

    /// How many capital letters a spelling has (D-106).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The count of its capital letters.
    private static func capitalCount(_ spelling: String) -> Int {
        spelling.filter(\.isUppercase).count
    }

    /// Whether a spelling's first letter that has a case is a capital (D-224).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True for *Elisa* and *'Abd*, false for *eLISA* and *de Klerk*.
    private static func startsWithCapital(_ spelling: String) -> Bool {
        spelling.first { $0.isUppercase || $0.isLowercase }?.isUppercase == true
    }

    /// A spelling with its first letter that has a case made a capital (D-224).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The spelling, changed only when that letter is a small one: *moon* gives
    ///   *Moon*.
    private static func capitalizingFirstLetter(_ spelling: String) -> String {
        guard let index = spelling.firstIndex(where: { $0.isUppercase || $0.isLowercase }),
            spelling[index].isLowercase
        else {
            return spelling
        }
        return spelling.replacingCharacters(
            in: index...index, with: spelling[index].uppercased())
    }
}
