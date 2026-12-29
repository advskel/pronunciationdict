import PronounceKit

/// The native forms of the names (REQ-MRG-13).
extension Merger {
    /// A name as the merge drafted it, by which its native forms are settled anew.
    private struct DraftedName {
        /// What makes it one entry.
        let entryID: EntryID

        /// Its records' pronunciations, without the forms that its search key gave it.
        let units: [MergeUnit]
    }

    /// What gives names their native forms.
    ///
    /// - Parameter records: Every source's records.
    /// - Returns: The placer.
    /// - Throws: `PipelineError.unrankedSource` for a source P-SRC does not list, and
    ///   `.mergeFailed` for a form that cannot be normalized.
    internal func nativePlacer(of records: [SourcedRecord]) throws(PipelineError) -> NativePlacer {
        var native: [RecordUnits] = []
        for record in records where record.isNativeForm {
            native.append(try Self.units(of: record))
        }
        return NativePlacer(
            records: native,
            origins: nameOrigins,
            struckOut: struckOut.union(reviewed.natives.struckOut(by: reviewed.looks))
        )
    }

    /// Gives the entries that are names the native forms that the review knows them by
    /// (REQ-MRG-13).
    ///
    /// It comes after the category step, which makes a word of what a source calls a name: the
    /// dress *A-line* is not the French *Aline*.
    ///
    /// - Parameters:
    ///   - placer: The native forms.
    ///   - drafts: The entries, with their kinds.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func addNativeForms(of placer: NativePlacer, to drafts: inout [EntryDraft])
        throws(PipelineError)
    {
        for index in drafts.indices {
            let units = placer.units(for: drafts[index].entryID)
            let isNative = drafts[index].units.contains { unit in
                !unit.pronunciation.language.isAmericanEnglish
            }
            if drafts[index].entryID.kind == .name, isNative || !units.isEmpty {
                drafts[index].units = placer.marked(
                    drafts[index].units + units, for: drafts[index].entryID)
                try drafts[index].rebuild(names: names)
            }
        }
    }

    /// The entries with the native forms that the cards show, once the review is done: those of
    /// every `name` settled by today's rules (D-515, D-521), and a name that the review added with
    /// its first ones.
    ///
    /// - Parameters:
    ///   - placer: The native forms.
    ///   - entries: The entries, as the review leaves them.
    ///   - drafts: The entries before it, with their records.
    ///   - accents: The step that spells the names, which knows those that get an accent back.
    /// - Returns: The entries, in the same order, and how many forms were left out.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func settlingNativeForms(
        of placer: NativePlacer, in entries: [Entry], drafts: [EntryDraft], accents: AccentStep
    ) throws(PipelineError) -> (entries: [Entry], leftOut: NativeCounts) {
        var drafted: [ExactText: DraftedName] = [:]
        for draft in drafts where draft.entry.kind == .name && draft.entry.isPlain {
            drafted[ExactText(draft.entry.spelling)] = DraftedName(
                entryID: draft.entryID, units: draft.units.filter { !$0.isPlaced })
        }
        var leftOut = NativeCounts()
        leftOut.struckOut = placer.struckOutCount
        var settled: [Entry] = []
        settled.reserveCapacity(entries.count)
        for entry in entries {
            guard entry.kind == .name, entry.isPlain else {
                settled.append(entry)
                continue
            }
            let name =
                drafted[ExactText(entry.spelling)]
                ?? DraftedName(
                    entryID: EntryID(
                        mergeKey: SpellingKeys.mergeKey(entry.spelling), kind: .name, context: ""),
                    units: [])
            let spelling = accents.ownSpelling(of: entry) ?? entry.spelling
            settled.append(
                try withNativeForms(
                    entry, spelled: spelling, of: name, by: placer, leftOut: &leftOut))
        }
        return (settled, leftOut)
    }

    /// A name with the native forms that its card shows.
    ///
    /// - Parameters:
    ///   - entry: The name, as the review leaves it.
    ///   - spelling: How it is spelled, with an accent that it gets back.
    ///   - name: The same as the merge drafted it.
    ///   - placer: The native forms.
    ///   - leftOut: How many forms were left out, which it adds to.
    /// - Returns: The name.
    /// - Throws: `PipelineError.mergeFailed` when it would break a rule.
    private func withNativeForms(
        _ entry: Entry,
        spelled spelling: String,
        of name: DraftedName,
        by placer: NativePlacer,
        leftOut: inout NativeCounts
    ) throws(PipelineError) -> Entry {
        let refused = placer.refused(for: name.entryID, spelled: spelling)
        leftOut.ofOtherOrigin += refused.ofOtherOrigin
        leftOut.ofOtherName += refused.ofOtherName
        let units = placer.marked(
            name.units + placer.units(for: name.entryID, spelled: spelling),
            for: name.entryID)
        let forms = NativeForms(of: units, spelling: entry.spelling, kind: .name, view: .card)
        leftOut.add(forms)
        let american = entry.pronunciations.filter(\.language.isAmericanEnglish)
        do {
            let natives = try forms.merged.map { form throws(EntryError) in
                try form.pronunciation(label: .original, noted: .withoutSense)
            }
            let every = american + natives
            return every == entry.pronunciations
                ? entry : try entry.with(pronunciations: try Entry.relabeled(every))
        } catch {
            throw .mergeFailed(spelling: entry.spelling, reason: "\(error)")
        }
    }
}
