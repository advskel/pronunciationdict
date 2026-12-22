/// Step 3's choice of a base, shared by the app's lookup and the pipeline's `gaps` (D-354).
extension WordForms {
    /// The entry a compound takes for one of its parts: the first `word` without a context that
    /// is spelled in small letters, or as the query spells the part (REQ-WF-4, D-277, D-407), so
    /// that no abbreviation becomes a part of a word in small letters.
    ///
    /// - Parameters:
    ///   - entries: The part's entries, in step 1's order (REQ-FLOW-4).
    ///   - typed: The part as the query spells it.
    /// - Returns: The entry, or nil.
    public static func compoundPart(in entries: [Entry], typed: String) -> Entry? {
        entries.first { entry in
            entry.isPlain && entry.kind == .word
                && (entry.spelling == typed || !entry.spelling.contains(where: \.isUppercase))
        }
    }

    /// Whether an entry is a base only after every other kind has had its turn (REQ-WF-1,
    /// D-407): a name, or a character of a story.
    ///
    /// - Parameter entry: A plain entry.
    /// - Returns: True for a `name` or `fiction`.
    private static func isTakenLast(_ entry: Entry) -> Bool {
        entry.kind == .name || entry.kind == .fiction
    }

    /// Step 3: the inflection built from the first base that gives one, every base's plain entry
    /// other than a `name` or `fiction` before any base's name or character (REQ-WF-1, D-244,
    /// D-398, D-407).
    ///
    /// Each base offers the first such entry, in the order the caller read them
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
        let found = inflection(of: spelling, bases: bases, skippingGeneratedOnly: false)
        // The question matters only when an entry the AI answers alone give was reached.
        guard found.metGeneratedOnly, await skipsGeneratedOnly() else {
            return found.entry
        }
        return inflection(of: spelling, bases: bases, skippingGeneratedOnly: true).entry
    }

    /// Step 3's choice when it is known whether AI-only entries are passed over: the inflection
    /// built from the first base that gives one (REQ-WF-1), for the merge too, which leaves out
    /// a possessive that this builds (REQ-MRG-11, D-400).
    ///
    /// - Parameters:
    ///   - spelling: The query as typed.
    ///   - bases: The query's bases in REQ-WF-1's order, each with its entries.
    ///   - skippingGeneratedOnly: Whether entries only the AI answers give are passed over: a
    ///     base then offers its first entry from another source.
    /// - Returns: The derived entry, or nil, and whether an entry that only the AI answers give
    ///   was the first of a base reached.
    public static func inflection(
        of spelling: String,
        bases: [(base: InflectionBase, entries: [Entry])],
        skippingGeneratedOnly: Bool
    ) -> (entry: Entry?, metGeneratedOnly: Bool) {
        var metGeneratedOnly = false
        for isLast in [false, true] {
            for (base, all) in bases {
                let entries = all.filter { $0.isPlain && isTakenLast($0) == isLast }
                metGeneratedOnly = metGeneratedOnly || entries.first?.isGeneratedOnly == true
                // D-353: the first from a source other than the AI answers.
                let entry =
                    skippingGeneratedOnly
                    ? entries.first { !$0.isGeneratedOnly } : entries.first
                if let entry,
                    let derived = inflection(spelling: spelling, base: entry, ending: base.ending)
                {
                    return (derived, metGeneratedOnly)
                }
            }
        }
        return (nil, metGeneratedOnly)
    }
}
