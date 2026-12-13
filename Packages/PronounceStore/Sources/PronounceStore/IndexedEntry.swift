import PronounceKit

/// An entry as the writer takes it: the entry with its place in `sort` order and its keys
/// (REQ-DB-4).
public struct IndexedEntry: Sendable, Hashable {
    /// The entry.
    public let entry: Entry

    /// Its place among all entries (REQ-IDX-3); each entry's is different.
    public let sort: Int

    /// Its search keys (REQ-IDX-1), at least one.
    public let keys: [String]

    /// Makes an indexed entry.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - sort: Its place in `sort` order.
    ///   - keys: Its search keys.
    public init(entry: Entry, sort: Int, keys: [String]) {
        self.entry = entry
        self.sort = sort
        self.keys = keys
    }
}
