import PronounceKit

/// The pronunciations of one entry that count as the same, joined into one (REQ-MRG-2 to -9).
internal struct MergedPronunciation: Sendable {
    /// The pronunciations joined, each with its source, at least one.
    internal let units: [MergeUnit]

    /// The one whose form is stored: from the highest-ranked source, and on a tie the first in
    /// code-point order of its IPA (REQ-MRG-2, D-112).
    internal let stored: MergeUnit

    /// Every source, in rank order, each once.
    internal let sources: [SourceCode]

    /// The rank of the best source (REQ-MRG-3).
    internal let bestRank: Int

    /// How many source families give it (REQ-MRG-3, REQ-MRG-5).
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

    /// Joins pronunciations that count as the same.
    ///
    /// Nothing here depends on the order of `units`: every choice among them is made by rank and
    /// then by code point (REQ-PIPE-2).
    ///
    /// - Parameter units: The pronunciations, at least one, in any order.
    internal init(units: [MergeUnit]) {
        self.units = units
        stored =
            units.min { first, second in
                if first.profile.rank != second.profile.rank {
                    return first.profile.rank < second.profile.rank
                }
                return first.pronunciation.ipa.precedesInCodePoints(second.pronunciation.ipa)
            } ?? units[0]
        let bySource = Dictionary(units.map { ($0.source, $0.profile) }) { first, _ in first }
        sources = bySource.keys.sorted { bySource[$0]?.rank ?? 0 < bySource[$1]?.rank ?? 0 }
        bestRank = stored.profile.rank
        familyCount = Set(units.map(\.profile.family)).count
        sourceLabel = Self.label(of: units)
        tags = PronunciationNote.distinct(units.flatMap(\.pronunciation.tags))
    }

    /// The label the sources set on pronunciations that count as the same (REQ-MRG-4).
    ///
    /// The highest-ranked source that set one wins (D-114). When that source set two, on two of
    /// its pronunciations, the first in code-point order of the label's code is kept, so the
    /// result is the same whichever arrived first (D-136, R1-46).
    ///
    /// - Parameter units: The pronunciations joined.
    /// - Returns: The label, or nil when no source set one.
    private static func label(of units: [MergeUnit]) -> PronunciationLabel? {
        let labeled = units.compactMap { unit in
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
        if first.familyCount != second.familyCount {
            return first.familyCount > second.familyCount
        }
        let firstIPA = first.stored.pronunciation.ipa
        let secondIPA = second.stored.pronunciation.ipa
        if ExactText(firstIPA) != ExactText(secondIPA) {
            return firstIPA.precedesInCodePoints(secondIPA)
        }
        return first.stored.pronunciation.language.code.precedesInCodePoints(
            second.stored.pronunciation.language.code)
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
