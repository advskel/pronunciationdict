/// Step 3's choice of a base, shared by the app's lookup and the pipeline's `gaps` (D-354).
extension WordForms {
    /// Step 3: the inflection built from the first base that gives one, every base's `word`
    /// entry before any base's `name` entry (REQ-WF-1, D-244).
    ///
    /// Each base offers the first entry of the kind sought, in the order the caller read them
    /// (D-248, D-277). An entry that only the AI answers give (`Entry.isGeneratedOnly`) is
    /// passed over when `skipsGeneratedOnly` says so: the lookup passes it over when step 4 has
    /// an automatic correction for the query (D-353), and `gaps` always (D-317, D-351). It is
    /// asked once, and only when such an entry would be used.
    ///
    /// - Parameters:
    ///   - spelling: The query as typed.
    ///   - bases: The query's bases in REQ-WF-1's order (`InflectionBase.candidates(of:)`), each
    ///     with its entries.
    ///   - skipsGeneratedOnly: Whether entries only the AI answers give are passed over.
    /// - Returns: The derived entry, or nil.
    public static func inflection(
        of spelling: String,
        bases: [(base: InflectionBase, entries: [Entry])],
        skipsGeneratedOnly: () async -> Bool
    ) async -> Entry? {
        var hasAsked = false
        var skips = false
        for kind in [EntryKind.word, .name] {
            for (base, entries) in bases {
                guard let first = entries.first(where: { $0.kind == kind }) else {
                    continue
                }
                var entry: Entry? = first
                if first.isGeneratedOnly {
                    if !hasAsked {
                        skips = await skipsGeneratedOnly()
                        hasAsked = true
                    }
                    if skips {
                        entry = sourcedEntry(of: kind, in: entries)
                    }
                }
                if let entry,
                    let derived = inflection(spelling: spelling, base: entry, ending: base.ending)
                {
                    return derived
                }
            }
        }
        return nil
    }

    /// A base's first entry of a kind from a source other than the AI answers (D-353).
    ///
    /// - Parameters:
    ///   - kind: The kind sought.
    ///   - entries: The base's entries, in the caller's order.
    /// - Returns: The entry, or nil when only the AI answers give one of that kind.
    private static func sourcedEntry(of kind: EntryKind, in entries: [Entry]) -> Entry? {
        entries.first { entry in entry.kind == kind && !entry.isGeneratedOnly }
    }
}
