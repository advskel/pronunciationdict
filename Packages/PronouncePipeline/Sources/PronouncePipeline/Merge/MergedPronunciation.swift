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

    /// The label a source set, from the highest-ranked source that set one (REQ-MRG-4, D-114).
    internal let sourceLabel: PronunciationLabel?

    /// Every tag, each once (REQ-MRG-2).
    internal let tags: Set<PronunciationTag>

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
        return units.map(\.profile.confidence).max() ?? PipelineConstants.overrideConfidence
    }

    /// False only when every source is the AI answers; a record's own flag is not used
    /// (REQ-MRG-9, D-114).
    internal var reviewed: Bool { !isOnlyGenerated }

    /// Joins pronunciations that count as the same.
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
        sourceLabel =
            units.filter { $0.pronunciation.label != nil }
            .min { $0.profile.rank < $1.profile.rank }?.pronunciation.label
        tags = Set(units.flatMap(\.pronunciation.tags))
    }

    /// Orders pronunciations: American ones first, then by best source rank, then more source
    /// families first, then IPA text in code-point order (REQ-MRG-3, REQ-MRG-7, D-114).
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
        return first.stored.pronunciation.ipa.precedesInCodePoints(second.stored.pronunciation.ipa)
    }

    /// Makes the pronunciation the dictionary stores.
    ///
    /// - Parameter label: Its label.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it breaks a rule of `04` §1.
    internal func pronunciation(label: PronunciationLabel) throws(EntryError) -> Pronunciation {
        try Pronunciation(
            ipa: stored.pronunciation.ipa,
            language: stored.pronunciation.language,
            label: label,
            sources: sources,
            confidence: confidence,
            note: PronunciationNote.text(of: tags),
            reviewed: reviewed
        )
    }
}
