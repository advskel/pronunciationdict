/// The drop list's file and format (REQ-MRG-10, D-188).
extension PipelineConstants {
    /// The drop list, from the repository's root (REQ-MRG-10, D-188).
    internal static let dropListPath = "data/drops.tsv"

    /// The fixture's drop list, in its folder (D-119, D-188).
    internal static let fixtureDropList = "drops.tsv"

    /// The columns of the drop list, in order (D-188): the entry, the pronunciation, a source
    /// that gives it, why it is wrong, a link that shows it, and the date checked.
    internal static let dropListColumns = [
        "spelling", "kind", "context", "lang", "ipa", "source", "reason", "link", "checked",
    ]

    /// How many of the drop list's first columns name one pronunciation of one entry (D-188).
    internal static let dropListTargetColumns = 5
}
