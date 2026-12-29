import PronounceKit
import PronounceStore

/// The reads the lookup and the suggestions make of the dictionary, so that tests can stand in
/// for them (`04` §4).
public protocol EntryReading: Sendable {
    /// The entries for a search key, in `sort` order (REQ-READ-1).
    ///
    /// - Parameter key: A search key (REQ-KEY-1).
    /// - Returns: The entries.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func entries(forKey key: String) async throws(DictionaryReadError) -> [Entry]

    /// How much the listed search keys take, for the in-memory key list (REQ-READ-2, P-DEV-6).
    ///
    /// - Returns: The size.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func keyListSize() async throws(DictionaryReadError) -> KeyListSize

    /// One page of the listed search keys in key order, for the in-memory key list (REQ-READ-2,
    /// D-404).
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil for the first page.
    ///   - limit: The most rows in the page.
    /// - Returns: The rows after `key`.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func searchKeys(after key: String?, limit: Int) async throws(DictionaryReadError)
        -> [SearchKeyRow]

    /// The search keys that start with some text, most popular first, then shortest, then by
    /// code points (REQ-READ-6).
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func searchKeys(startingWith prefix: String, limit: Int) async throws(DictionaryReadError)
        -> [SearchKeyRow]

    /// The same for the keys the in-memory key list does not have (REQ-READ-6, D-404).
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key.
    ///   - limit: The most rows.
    /// - Returns: The rows that are not listed.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func unlistedSearchKeys(startingWith prefix: String, limit: Int)
        async throws(DictionaryReadError) -> [SearchKeyRow]

    /// The rare names' keys that start with some text, in the same order (REQ-READ-6, REQ-DB-11).
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func rareKeys(startingWith prefix: String, limit: Int) async throws(DictionaryReadError)
        -> [SearchKeyRow]

    /// Whether a key the in-memory key list does not have starts with some text (REQ-READ-8,
    /// D-404).
    ///
    /// - Parameter prefix: The start of a search key.
    /// - Returns: True when one does, a rare name's included.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func hasUnlistedKey(startingWith prefix: String) async throws(DictionaryReadError) -> Bool

    /// The popularity of one search key, listed or not (REQ-READ-7, D-497).
    ///
    /// - Parameter key: A search key (REQ-KEY-1).
    /// - Returns: Its popularity, or nil when the dictionary has no such key.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func popularity(ofKey key: String) async throws(DictionaryReadError) -> Int?

    /// The entries whose spelling and context hold every word of a query as a prefix, in `sort`
    /// order (REQ-READ-3).
    ///
    /// - Parameters:
    ///   - query: What the user typed.
    ///   - limit: The most entries, or nil for all.
    /// - Returns: The entries.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func fullTextMatches(for query: String, limit: Int?) async throws(DictionaryReadError)
        -> [Entry]
}
