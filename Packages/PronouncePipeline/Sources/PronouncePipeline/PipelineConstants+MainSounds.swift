/// The table of the words' main sounds (REQ-MRG-18, D-541).
extension PipelineConstants {
    /// The table, from the repository's root; checked by hand.
    internal static let mainSoundsPath = "data/main-sounds.tsv"

    /// The columns of the table, in order.
    internal static let mainSoundsColumns = [
        "spelling", "kind", "sounds", "added", "without_note", "source_1", "link_1", "source_2",
        "link_2", "checked", "notes",
    ]

    /// What stands between two sounds of a row.
    internal static let mainSoundsSeparator = ", "

    /// The confidence of a sound that the table adds, the override list's (P-CONF-1).
    internal static let addedSoundConfidence = 1.0
}
