import PronounceKit

/// The pronunciations of one entry that count as the same, joined into one (REQ-MRG-2 to -9).
internal struct MergedPronunciation: Sendable {
    /// The pronunciations joined, each with its source, at least one.
    internal let units: [MergeUnit]

    /// The one whose form is stored: the text that most of the sources give, then the text of
    /// the highest-ranked source, then the first in code-point order (REQ-MRG-2, D-112, D-215).
    internal let stored: MergeUnit

    /// Every source, in rank order, each once.
    internal let sources: [SourceCode]

    /// The rank of the best source (REQ-MRG-3), an article that joined behind not counting
    /// beside the entry's own sources (REQ-CAT-5).
    internal let bestRank: Int

    /// How many source families give it, counted as `bestRank` is, which orders it
    /// (REQ-MRG-3, REQ-CAT-5).
    private let rankedFamilies: Int

    /// How many source families give it, whichever way they joined (REQ-MRG-5).
    internal let familyCount: Int

    /// The label a source set: the highest-ranked source's, and of two that one source set, the
    /// first in code-point order of its code (REQ-MRG-4, D-114, D-136).
    internal let sourceLabel: PronunciationLabel?

    /// Every tag, each exact text once, in the order of a note (REQ-MRG-2, REQ-MRG-6).
    internal let tags: [PronunciationTag]

    /// Whether it is American English rather than an original language (REQ-MRG-7).
    internal var isAmerican: Bool { stored.pronunciation.language.isAmericanEnglish }

    /// Whether its only source is the AI answers, which labels it `ai` (REQ-MRG-4).
    internal var isOnlyGenerated: Bool { sources == [PipelineConstants.generated] }

    /// Its confidence: 1.00 with the override list, 0.90 when two or more families agree, and
    /// otherwise the highest value among its sources (REQ-MRG-5, P-CONF-1 to -3, D-114).
    internal var confidence: Double {
        if sources.contains(PipelineConstants.override) {
            return PipelineConstants.overrideConfidence
        }
        if familyCount > 1 {
            return PipelineConstants.agreementConfidence
        }
        return units.map(\.profile.confidence).max() ?? stored.profile.confidence
    }

    /// Each source's references from the records joined, each once, in order (REQ-MRG-2,
    /// REQ-DB-10, D-158).
    internal var references: [SourceReference] {
        Set(
            units.compactMap { unit in
                unit.reference.map { SourceReference(source: unit.source, text: $0) }
            }
        ).sorted()
    }

    /// False only when every source is the AI answers; a record's own flag is not used
    /// (REQ-MRG-9, D-114).
    internal var reviewed: Bool { !isOnlyGenerated }

    /// Whether only articles that joined the entry behind it give it (REQ-CAT-5, D-407).
    internal var isBehind: Bool { units.allSatisfy(\.isBehind) }

    /// The earliest place among its records' pronunciations of the ones joined (D-360).
    private var recordPosition: Int { units.map(\.position).min() ?? 0 }

    /// Joins pronunciations that count as the same.
    ///
    /// Nothing here depends on the order of `units`: every choice among them is made by rank and
    /// then by code point (REQ-PIPE-2).
    ///
    /// - Parameter units: The pronunciations, at least one, in any order.
    internal init(units: [MergeUnit]) {
        self.units = units
        stored = Self.shown(among: units)
        let bySource = Dictionary(units.map { ($0.source, $0.profile) }) { first, _ in first }
        sources = bySource.keys.sorted { bySource[$0]?.rank ?? 0 < bySource[$1]?.rank ?? 0 }
        let own = units.filter { !$0.isBehind }
        let ranked = own.isEmpty ? units : own
        bestRank = ranked.map(\.profile.rank).min() ?? stored.profile.rank
        rankedFamilies = Set(ranked.map(\.profile.family)).count
        familyCount = Set(units.map(\.profile.family)).count
        sourceLabel = Self.label(of: units)
        tags = PronunciationNote.distinct(units.flatMap(\.pronunciation.tags))
    }

    /// The pronunciation whose text is shown for those that count as the same (REQ-MRG-2,
    /// D-215).
    ///
    /// It is the text that the most sources give, each source counted once: *Mary* shows the
    /// ˈmɛɹi of three sources, not Wikipedia's ˈmɛˌɹi. Of texts that as many sources give, the
    /// one from the highest-ranked source wins, then the first in code-point order (D-112).
    ///
    /// - Parameter units: The pronunciations joined, at least one.
    /// - Returns: The one from the best source among those with the text shown.
    private static func shown(among units: [MergeUnit]) -> MergeUnit {
        let byText = Dictionary(grouping: units) { ExactText($0.pronunciation.ipa) }
        let texts = byText.values.map { group in
            (sources: Set(group.map(\.source)).count, best: group.min(by: outranks) ?? group[0])
        }
        let chosen = texts.min { first, second in
            first.sources != second.sources
                ? first.sources > second.sources : outranks(first.best, second.best)
        }
        return chosen?.best ?? units[0]
    }

    /// Whether one pronunciation comes before another by its source's rank, then by its IPA in
    /// code-point order.
    ///
    /// - Parameters:
    ///   - first: One pronunciation.
    ///   - second: Another.
    /// - Returns: True when `first` comes first.
    private static func outranks(_ first: MergeUnit, _ second: MergeUnit) -> Bool {
        if first.profile.rank != second.profile.rank {
            return first.profile.rank < second.profile.rank
        }
        return first.pronunciation.ipa.precedesInCodePoints(second.pronunciation.ipa)
    }

    /// The label the sources set on pronunciations that count as the same (REQ-MRG-4).
    ///
    /// The highest-ranked source that set one wins (D-114); a label the AI answers set is not
    /// kept (D-320). When that source set two, on two of
    /// its pronunciations, the first in code-point order of the label's code is kept, so the
    /// result is the same whichever arrived first (D-136, R1-46).
    ///
    /// - Parameter units: The pronunciations joined.
    /// - Returns: The label, or nil when no source set one.
    private static func label(of units: [MergeUnit]) -> PronunciationLabel? {
        // D-320: the AI answers' labels are not kept.
        let labeled = units.filter { $0.source != PipelineConstants.generated }.compactMap { unit in
            unit.pronunciation.label.map { (rank: unit.profile.rank, label: $0) }
        }
        let labelRank = labeled.map(\.rank).min()
        let labels = labeled.filter { $0.rank == labelRank }.map(\.label)
        return labels.min { $0.code.precedesInCodePoints($1.code) }
    }

    /// Orders pronunciations: American ones first, then by best source rank, then more source
    /// families first, then IPA text in code-point order, then the language code in code-point
    /// order (REQ-MRG-3, REQ-MRG-7, D-114, D-136).
    ///
    /// The language code comes last so that the same original-language text in two languages has
    /// one order in every build (REQ-PIPE-2, R1-45). Two pronunciations of one entry never share
    /// both text and language, so the order is total.
    ///
    /// - Parameters:
    ///   - first: One pronunciation.
    ///   - second: Another.
    /// - Returns: True when `first` comes first.
    internal static func precedes(_ first: Self, _ second: Self) -> Bool {
        if first.isAmerican != second.isAmerican {
            return first.isAmerican
        }
        if first.bestRank != second.bestRank {
            return first.bestRank < second.bestRank
        }
        if first.rankedFamilies != second.rankedFamilies {
            return first.rankedFamilies > second.rankedFamilies
        }
        let firstIPA = first.stored.pronunciation.ipa
        let secondIPA = second.stored.pronunciation.ipa
        if ExactText(firstIPA) != ExactText(secondIPA) {
            return firstIPA.precedesInCodePoints(secondIPA)
        }
        return first.stored.pronunciation.language.code.precedesInCodePoints(
            second.stored.pronunciation.language.code)
    }

    /// Orders an entry's pronunciations (REQ-MRG-3, REQ-MRG-7, D-360).
    ///
    /// They are ordered by `precedes`, except that when every American one comes from the AI
    /// answers alone, those keep the order of their record, the generator's most common first
    /// (D-360). *Katlyn*'s record gives ˈkætlɪn, then ˈkeɪtlɪn, and the entry keeps that order.
    /// Original-language ones come after, as ever.
    ///
    /// - Parameter merged: The entry's pronunciations, in any order.
    /// - Returns: The pronunciations in the entry's order.
    internal static func ordered(_ merged: [Self]) -> [Self] {
        let byRank = merged.sorted(by: precedes)
        // REQ-CAT-5: an article's sounds that the entry lacks follow the entry's own.
        let sorted = byRank.filter { !$0.isBehind } + byRank.filter(\.isBehind)
        let american = sorted.filter(\.isAmerican)
        guard !american.isEmpty, american.allSatisfy(\.isOnlyGenerated) else {
            return sorted
        }
        // D-360: the record's order; two at one place, which two records could give, keep
        // REQ-MRG-3's order.
        let inRecordOrder = american.sorted { first, second in
            first.recordPosition != second.recordPosition
                ? first.recordPosition < second.recordPosition : precedes(first, second)
        }
        return inRecordOrder + sorted.filter { !$0.isAmerican }
    }

    /// Makes the pronunciation the dictionary stores.
    ///
    /// - Parameters:
    ///   - label: Its label.
    ///   - keepsPartsOfSpeech: Whether its note names parts of speech: only in an entry with
    ///     more than one American pronunciation (REQ-MRG-6, D-147).
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it breaks a rule of `04` §1.
    internal func pronunciation(label: PronunciationLabel, keepsPartsOfSpeech: Bool)
        throws(EntryError) -> Pronunciation
    {
        let noted = keepsPartsOfSpeech ? tags : PronunciationNote.withoutPartsOfSpeech(tags)
        return try Pronunciation(
            ipa: stored.pronunciation.ipa,
            language: stored.pronunciation.language,
            label: label,
            sources: sources,
            confidence: confidence,
            note: PronunciationNote.text(of: noted),
            reviewed: reviewed,
            references: references
        )
    }
}
