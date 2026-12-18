/// Why a key cannot join a `SearchKeyList`.
public enum SearchKeyListError: Error, Sendable, Hashable {
    /// The key is empty, which no search key is (REQ-KEY-2).
    case emptyKey

    /// The key does not come after the last one in code-point order: the list is the
    /// `search_key` table in key order (REQ-READ-2).
    case outOfOrder(String)
}
