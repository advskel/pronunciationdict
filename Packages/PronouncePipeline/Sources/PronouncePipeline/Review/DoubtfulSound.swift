/// A pronunciation of ours that a reviewer doubts or says otherwise, one line of
/// `data/out/doubtful.tsv` (REQ-REV-14).
internal struct DoubtfulSound: Sendable, Hashable {
    /// The names of the columns.
    internal static let header =
        ["popularity", "spelling", "kind", "context", "ours", "sources", "reviewer", "second"]
        .joined(separator: "\t")

    /// The popularity of the spelling.
    internal let popularity: Int

    /// The spelling.
    internal let spelling: String

    /// The code of the kind.
    internal let kind: String

    /// The context, if any.
    internal let context: String

    /// Our pronunciation.
    internal let ours: String

    /// The codes of its sources.
    internal let sources: [String]

    /// The reviewer's pronunciation; empty when the reviewer only doubts ours.
    internal let reviewers: String

    /// What became of it (REQ-REV-15).
    internal let fate: SoundFate

    /// The line of the file.
    internal var line: String {
        [
            String(popularity), spelling, kind, context, ours, sources.joined(separator: ", "),
            reviewers.isEmpty ? "doubted" : reviewers, fate.rawValue,
        ]
        .joined(separator: "\t")
    }
}
