import Foundation

/// Everything the writer puts into a dictionary file (`04` §3).
public struct DictionaryContents: Sendable, Hashable {
    /// The source manifest's data version, its date or its date and revision, written as
    /// `data_version` (REQ-DB-2, D-212).
    public let dataVersion: String

    /// The sources, in any order.
    public let sources: [DictionarySource]

    /// The entries, in any order: the writer orders them by `sort` (REQ-DB-7).
    public let entries: [IndexedEntry]

    /// One row for each distinct key of the entries, in any order (REQ-DB-5).
    public let searchKeys: [SearchKeyRow]

    /// Where a `RareNameFile` holds further names, none of whose keys an entry has, or nil when
    /// every name is among the entries (REQ-DB-11).
    public var rareNames: URL?

    /// Makes the contents of a dictionary.
    ///
    /// - Parameters:
    ///   - dataVersion: The data version.
    ///   - sources: The sources.
    ///   - entries: The entries.
    ///   - searchKeys: The search keys.
    public init(
        dataVersion: String,
        sources: [DictionarySource],
        entries: [IndexedEntry],
        searchKeys: [SearchKeyRow]
    ) {
        self.dataVersion = dataVersion
        self.sources = sources
        self.entries = entries
        self.searchKeys = searchKeys
    }
}
