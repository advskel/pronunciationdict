/// The table's sounds in Chinese names (REQ-MRG-14, D-485, D-487).
extension PipelineConstants {
    /// The names taken as Chinese that no source marks so, or that other languages share, from the
    /// repository's root; checked by hand.
    internal static let chineseListPath = "data/pinyin.tsv"

    /// The fixture's list of them, in its folder (D-119).
    internal static let fixtureChineseList = "pinyin.tsv"

    /// The columns of the list, in order: the entry, and why it is listed.
    internal static let chineseListColumns = ["spelling", "kind", "context", "why"]

    /// Why an entry is listed: no source has a Chinese form of it, or other languages have the name
    /// too and it is mainly Chinese.
    internal static let chineseListReasons: Set<String> = ["unmarked", "shared"]

    /// The language of a Chinese form.
    internal static let chineseLanguage = "zh"

    /// D-487: a last name less than this share of whose bearers are Asian keeps its own sound
    /// first.
    internal static let chineseNameShare = 0.5

    /// D-487: the note of the table's sound where it does not come first.
    internal static let chineseNameNote = "Chinese name"
}
