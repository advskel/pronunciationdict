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

    /// How many of the best source's records give it, counted by their references: *Kenya* and
    /// *Outline of Kenya* both give ˈkɛnjə (D-426).
    private let bestRecords: Int

    /// Its first place among the pronunciations of a record of the best source, from 0; 0 for
    /// a source whose order says nothing (D-426).
    private let bestPosition: Int

    /// How many source families give it, whichever way they joined (REQ-MRG-5).
    internal let familyCount: Int

    /// The label a source set: the highest-ranked source's, and of two that one source set, the
    /// first in code-point order of its code (REQ-MRG-4, D-114, D-136).
    internal let sourceLabel: PronunciationLabel?

    /// Every tag, each exact text once, in the order of a note, or only the override list's when it
    /// gives some (REQ-MRG-2, REQ-MRG-6, D-438).
    internal let tags: [PronunciationTag]

    /// Whether it is American English rather than an original language (REQ-MRG-7).
    internal var isAmerican: Bool { stored.pronunciation.language.isAmericanEnglish }

    /// How its own language writes it, from the best source that says; a traditional form from any
    /// of them that writes it the same (REQ-MRG-13).
    internal let written: NativeSpelling?

    /// The language.
    internal var language: LanguageTag { stored.pronunciation.language }

    /// Whether only the language is known, neither a spelling nor a sound (D-473).
    internal var isLanguageAlone: Bool { written == nil && stored.pronunciation.ipa.isEmpty }

    /// Whether it is of a language that an English entry says the name comes from (D-482).
    internal var isOfOrigin: Bool { units.contains(where: \.isOfOrigin) }

    /// Its place among the forms Wikidata's record gives, the most bearers first; the last for
    /// one that Wikidata does not give.
    internal var wikidataPlace: Int {
        units.filter { $0.source == PipelineConstants.wikidata }.map(\.position).min() ?? .max
    }

    /// Whether its only source is the AI answers, which labels it `ai` (REQ-MRG-4).
    internal var isOnlyGenerated: Bool { sources == [PipelineConstants.generated] }

    /// Its confidence: 1.00 with the override list, 0.90 when two or more families agree, and
    /// otherwise the highest value among its sources (REQ-MRG-5, P-CONF-1 to -3, D-114).
    internal var confidence: Double {
        if isOverridden {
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

    /// Whether the override list gives it (P-CONF-1, D-438).
    internal var isOverridden: Bool { sources.contains(PipelineConstants.override) }

    /// False only when every source is the AI answers; a record's own flag is not used
    /// (REQ-MRG-9, D-114).
    ///
    /// For a native form, also when the AI alone gives its spelling or its
    /// sound (REQ-MRG-13).
    internal var reviewed: Bool {
        let sourced = units.filter { $0.source != PipelineConstants.generated }.map(\.pronunciation)
        return !sourced.isEmpty
            && (stored.pronunciation.ipa.isEmpty || sourced.contains { !$0.ipa.isEmpty })
            && (written == nil || sourced.contains { $0.written != nil })
    }

    /// Whether only guides to people and places give it, Wikipedia, Say How?, or VOA, which on an
    /// entry without a context counts for less than two dictionaries that agree (REQ-MRG-3,
    /// D-417, D-427).
    private var isOnlyFromGuides: Bool { sources.allSatisfy(PipelineConstants.guides.contains) }

    /// Whether two or more source families other than the guides and the AI answers give it
    /// (REQ-MRG-3, D-417, D-427).
    private var isAgreed: Bool {
        let others = units.filter { unit in
            !PipelineConstants.guides.contains(unit.source)
                && unit.source != PipelineConstants.generated
        }
        return Set(others.map(\.profile.family)).count >= PipelineConstants.agreeingFamilies
    }

    /// Whether only an article or a word that joined the entry behind it gives it (REQ-CAT-4,
    /// REQ-CAT-5, D-415, D-426).
    internal var isBehind: Bool { units.allSatisfy(\.isBehind) }

    /// The earliest place among its records' pronunciations of the ones joined (D-360).
    private var recordPosition: Int { units.map(\.position).min() ?? 0 }

    /// Joins pronunciations that count as the same.
    ///
    /// Nothing here depends on the order of `units`: every choice among them is made by rank, by
    /// the place in a record, and by code point (REQ-PIPE-2).
    ///
    /// - Parameter units: The pronunciations, at least one, in any order.
    internal init(units: [MergeUnit]) {
        self.units = units
        // A form without a sound joins one with it (REQ-MRG-13).
        let sounding = units.filter { !$0.pronunciation.ipa.isEmpty }
        stored = Self.shown(among: sounding.isEmpty ? units : sounding)
        written = Self.spelling(among: units)
        let bySource = Dictionary(units.map { ($0.source, $0.profile) }) { first, _ in first }
        sources = bySource.keys.sorted { bySource[$0]?.rank ?? 0 < bySource[$1]?.rank ?? 0 }
        let own = units.filter { !$0.isBehind }
        let ranked = own.isEmpty ? units : own
        bestRank = ranked.map(\.profile.rank).min() ?? stored.profile.rank
        let best = ranked.filter { [bestRank] in $0.profile.rank == bestRank }
        bestRecords = Set(best.map { $0.reference ?? "" }).count
        // D-426: only where the source gives the most common first.
        let ordered = best.filter { PipelineConstants.sourcesByUse.contains($0.source) }
        bestPosition = ordered.map(\.position).min() ?? 0
        rankedFamilies = Set(ranked.map(\.profile.family)).count
        familyCount = Set(units.map(\.profile.family)).count
        sourceLabel = Self.label(of: units)
        // D-438: the override list's own tags say what the note says.
        let checked = units.filter { $0.source == PipelineConstants.override }
            .flatMap(\.pronunciation.tags)
        tags = PronunciationNote.distinct(
            checked.isEmpty ? units.flatMap(\.pronunciation.tags) : checked)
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

    /// The native spelling of joined pronunciations.
    ///
    /// - Parameter units: The pronunciations joined.
    /// - Returns: The spelling, or nil when none has one.
    private static func spelling(among units: [MergeUnit]) -> NativeSpelling? {
        let spelled = units.filter { $0.pronunciation.written != nil }
            .sorted(by: outranks)
            .compactMap(\.pronunciation.written)
        return spelled.first.map { first in
            NativeSpelling(
                first.text, traditional: spelled.lazy.compactMap(\.traditional).first)
        }
    }

    /// Whether one pronunciation comes before another by its source's rank, then by its IPA in
    /// code-point order.
    ///
    /// - Parameters:
    ///   - first: One pronunciation.
    ///   - second: Another.
    /// - Returns: True when `first` comes first.
    internal static func outranks(_ first: MergeUnit, _ second: MergeUnit) -> Bool {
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

    /// Orders pronunciations: American ones first, then by best source rank, then the override
    /// list's own by their place in its line (D-438), then more source families first, then for
    /// American ones as that source has them, more of its records first and then their own order
    /// (D-426), then IPA text in code-point order, then the language code in code-point order
    /// (REQ-MRG-3, REQ-MRG-7, D-114, D-136).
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
        if first.isAmerican, first.isOverridden, second.isOverridden,
            first.bestPosition != second.bestPosition
        {
            return first.bestPosition < second.bestPosition
        }
        if first.rankedFamilies != second.rankedFamilies {
            return first.rankedFamilies > second.rankedFamilies
        }
        if first.isAmerican, first.bestRecords != second.bestRecords {
            return first.bestRecords > second.bestRecords
        }
        if first.isAmerican, first.bestPosition != second.bestPosition {
            return first.bestPosition < second.bestPosition
        }
        let firstIPA = first.stored.pronunciation.ipa
        let secondIPA = second.stored.pronunciation.ipa
        if ExactText(firstIPA) != ExactText(secondIPA) {
            return firstIPA.precedesInCodePoints(secondIPA)
        }
        let codes = (first.language.code, second.language.code)
        guard codes.0 == codes.1 else {
            return codes.0.precedesInCodePoints(codes.1)
        }
        // REQ-MRG-13: of two spellings in one language, the first in code-point order.
        return (first.written?.text ?? "").precedesInCodePoints(second.written?.text ?? "")
    }

    /// Orders an entry's pronunciations (REQ-MRG-3, REQ-MRG-7, D-360).
    ///
    /// They are ordered by `precedes`, except that when every American one comes from the AI
    /// answers alone, those keep the order of their record, the generator's most common first
    /// (D-360). *Katlyn*'s record gives ˈkætlɪn, then ˈkeɪtlɪn, and the entry keeps that order.
    /// Original-language ones come after, as ever.
    ///
    /// - Parameters:
    ///   - merged: The entry's pronunciations, in any order.
    ///   - hasContext: Whether the entry has a context, of which Wikipedia's article then tells
    ///     (D-417).
    /// - Returns: The pronunciations in the entry's order.
    internal static func ordered(_ merged: [Self], hasContext: Bool) -> [Self] {
        let ranked = merged.sorted(by: precedes)
        let byRank = hasContext ? ranked : agreedFirst(ranked)
        // REQ-CAT-5: an article's sounds that the entry lacks follow the entry's own. D-426: so
        // do those of a word that joins it, unless two families agree on them and on none of its.
        let own = byRank.filter { !$0.isBehind }
        let hasAgreed = own.contains { $0.isAmerican && $0.isAgreed }
        let isLeading = { (joined: Self) in
            !hasAgreed && joined.isBehind && joined.isAmerican && joined.isAgreed
        }
        let sorted =
            byRank.filter(isLeading) + own + byRank.filter { $0.isBehind && !isLeading($0) }
        let american = sorted.filter(\.isAmerican)
        // REQ-MRG-7: an article's American sounds stand before the originals too.
        let originals = sorted.filter { !$0.isAmerican }
        guard !american.isEmpty, american.allSatisfy(\.isOnlyGenerated) else {
            return american + originals
        }
        // D-360: the record's order; two at one place, which two records could give, keep
        // REQ-MRG-3's order.
        let inRecordOrder = american.sorted { first, second in
            first.recordPosition != second.recordPosition
                ? first.recordPosition < second.recordPosition : precedes(first, second)
        }
        return inRecordOrder + originals
    }

    /// Pronunciations with those only the guides give after the last one that two or more other
    /// source families give (REQ-MRG-3, D-417): *Jose* begins with hoʊˈzeɪ, not with the dʒoʊz
    /// of a Cornish surname, and *Philippines* with ˈfɪləˌpinz.
    ///
    /// - Parameter ranked: The pronunciations by rank.
    /// - Returns: The pronunciations, otherwise in the same order.
    private static func agreedFirst(_ ranked: [Self]) -> [Self] {
        guard let last = ranked.lastIndex(where: { $0.isAmerican && $0.isAgreed }) else {
            return ranked
        }
        let upTo = ranked[...last]
        return upTo.filter { !$0.isOnlyFromGuides } + upTo.filter(\.isOnlyFromGuides)
            + ranked[ranked.index(after: last)...]
    }

    /// Makes the pronunciation the dictionary stores.
    ///
    /// - Parameters:
    ///   - label: Its label.
    ///   - noted: Which of its tags its note says (REQ-MRG-6, D-147).
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it breaks a rule of `04` §1.
    internal func pronunciation(label: PronunciationLabel, noted: NotedTags)
        throws(EntryError) -> Pronunciation
    {
        try Pronunciation(
            ipa: stored.pronunciation.ipa,
            language: stored.pronunciation.language,
            label: label,
            sources: sources,
            confidence: confidence,
            note: PronunciationNote.text(of: noted.kept(tags)),
            reviewed: reviewed,
            references: references,
            written: written
        )
    }
}
