import PronounceKit

/// Removes the drop list's pronunciations from the entries the merge has placed records in,
/// before pronunciations are joined (REQ-MRG-10, D-188, D-208).
///
/// Every row is matched against the entries as they were placed, before any row removes
/// anything, so neither the order of the rows nor the order of the records changes what is
/// removed (REQ-PIPE-2).
internal enum DropMatcher {
    /// Applies a drop list.
    ///
    /// A row names one entry and one pronunciation that its source gives there, by its exact
    /// IPA and language. Every pronunciation of that entry in its group (`SoundGroups`: the same
    /// sound by REQ-MRG-2, linked through the entry's other forms as the merge joins them, D-215),
    /// or for an original language with the same language and text, is removed, whichever source
    /// gives it; an entry left with none is removed too.
    ///
    /// - Parameters:
    ///   - list: The drop list.
    ///   - placed: The pronunciations of each entry, changed in place.
    /// - Returns: What each row removed, in the order of the entries' spellings, then kinds,
    ///   contexts, and texts, whatever the order of the rows.
    /// - Throws: `PipelineError.invalidRecord`, with the row's line, for a row that names no
    ///   entry, whose source does not give its pronunciation there, or whose pronunciation is an
    ///   override line's.
    internal static func apply(
        _ list: DropList, to placed: inout [EntryID: [MergeUnit]]
    ) throws(PipelineError) -> [DroppedPronunciation] {
        var removals: [EntryID: Set<SoundGroups.Group>] = [:]
        var matches: [(row: DropRow, entryID: EntryID)] = []
        for row in list.rows {
            let found = try match(row, in: placed, file: list.file)
            removals[found.entryID, default: []].formUnion(found.groups)
            matches.append((row, found.entryID))
        }
        var dropped: [DroppedPronunciation] = []
        for (row, entryID) in matches {
            let units = placed[entryID] ?? []
            let gone = removals[entryID] ?? []
            let groups = SoundGroups(units.map(\.identity))
            let leftNothing = units.allSatisfy { gone.contains(groups.group(of: $0.identity)) }
            dropped.append(removed(by: row, from: units, leftNothing: leftNothing))
        }
        for (entryID, gone) in removals {
            let units = placed[entryID] ?? []
            let groups = SoundGroups(units.map(\.identity))
            let kept = units.filter { !gone.contains(groups.group(of: $0.identity)) }
            placed[entryID] = kept.isEmpty ? nil : kept
        }
        return dropped.sorted(by: precedes)
    }

    /// What one row removes from its entry, for the report.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - units: The entry's pronunciations, before any row removed one.
    ///   - leftNothing: Whether the rows leave the entry no pronunciation.
    /// - Returns: The row with every source and every text of the sound it removes.
    private static func removed(
        by row: DropRow, from units: [MergeUnit], leftNothing: Bool
    ) -> DroppedPronunciation {
        let groups = SoundGroups(units.map(\.identity))
        let gone = Set(named(by: row, among: units).map { groups.group(of: $0.identity) })
        let removed = units.filter { gone.contains(groups.group(of: $0.identity)) }
        let ranks = Dictionary(removed.map { ($0.source, $0.profile.rank) }) { first, _ in first }
        return DroppedPronunciation(
            row: row,
            sources: ranks.keys.sorted { ranks[$0] ?? 0 < ranks[$1] ?? 0 },
            texts: Set(removed.map { ExactText($0.pronunciation.ipa) }).map(\.text)
                .sorted { $0.precedesInCodePoints($1) },
            leftNothing: leftNothing
        )
    }

    /// The entry a row names: the one with the merge key of its spelling, its kind, and its
    /// context, and, where a form of spelling is set apart, the row's own (D-189, D-227).
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - placed: The pronunciations of each entry.
    /// - Returns: The entry's identity, or nil when no records were placed in such an entry.
    internal static func entryID(of row: DropRow, in placed: [EntryID: [MergeUnit]]) -> EntryID? {
        let main = EntryID(
            mergeKey: SpellingKeys.mergeKey(row.spelling), kind: row.kind, context: row.context)
        let form = SpellingForm.of(row.spelling)
        let accented = main.with(SpellingForm(accents: form.accents, isCapitalsOnly: false))
        let base = placed[accented] == nil ? main : accented
        let own = base.with(SpellingForm(accents: base.form.accents, isCapitalsOnly: true))
        let named = form.isCapitalsOnly && placed[own] != nil ? own : base
        return placed[named] == nil ? nil : named
    }

    /// Matches one row against the entries.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - placed: The pronunciations of each entry.
    ///   - file: The drop list's path, for messages.
    /// - Returns: The entry the row names and the groups of the pronunciations it removes.
    /// - Throws: `PipelineError.invalidRecord` when the row matches nothing or an override line.
    private static func match(
        _ row: DropRow, in placed: [EntryID: [MergeUnit]], file: String
    ) throws(PipelineError) -> (entryID: EntryID, groups: Set<SoundGroups.Group>) {
        let entry = "the \(row.kind.code) \(row.spelling)"
        guard let entryID = entryID(of: row, in: placed), let units = placed[entryID] else {
            let reason = "no source gives \(entry) with the context \"\(row.context)\""
            throw .invalidRecord(file: file, line: row.line, reason: reason)
        }
        // D-208, D-215: the sound named is removed in the group the merge would join it in.
        let grouping = SoundGroups(units.map(\.identity))
        let groups = Set(named(by: row, among: units).map { grouping.group(of: $0.identity) })
        guard !groups.isEmpty else {
            let reason =
                "\(row.source.rawValue) does not give \(entry) the \(row.language.code) "
                + "pronunciation \(row.ipa); a stale row is removed or corrected"
            throw .invalidRecord(file: file, line: row.line, reason: reason)
        }
        let isOverridden = units.contains { unit in
            unit.source == PipelineConstants.override
                && groups.contains(grouping.group(of: unit.identity))
        }
        guard !isOverridden else {
            let reason =
                "\(row.ipa) is an override line's pronunciation of \(entry); a row never "
                + "removes one (D-208)"
            throw .invalidRecord(file: file, line: row.line, reason: reason)
        }
        return (entryID, groups)
    }

    /// The pronunciations of an entry that a row names: those its source gives with its exact
    /// IPA and language.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - units: The entry's pronunciations.
    /// - Returns: The ones the row names.
    private static func named(by row: DropRow, among units: [MergeUnit]) -> [MergeUnit] {
        units.filter { unit in
            unit.source == row.source && unit.pronunciation.language == row.language
                && ExactText(unit.pronunciation.ipa) == ExactText(row.ipa)
        }
    }

    /// Orders what was dropped for the report: by spelling, then kind, context, language, and
    /// text, in code-point order, so that the report does not depend on the order of the rows.
    ///
    /// - Parameters:
    ///   - first: One drop.
    ///   - second: Another.
    /// - Returns: True when `first` comes first.
    private static func precedes(
        _ first: DroppedPronunciation, _ second: DroppedPronunciation
    ) -> Bool {
        let texts = [first, second].map { drop in
            [
                drop.row.spelling, drop.row.kind.code, drop.row.context, drop.row.language.code,
                drop.row.ipa,
            ]
        }
        for (one, other) in zip(texts[0], texts[1]) where ExactText(one) != ExactText(other) {
            return one.precedesInCodePoints(other)
        }
        return false
    }
}
