import PronounceKit
import PronounceStore

/// The one read the lookup makes of the dictionary, so that tests can stand in for it
/// (REQ-READ-1).
public protocol EntryReading: Sendable {
    /// The entries for a search key, in `sort` order (REQ-READ-1).
    ///
    /// - Parameter key: A search key (REQ-KEY-1).
    /// - Returns: The entries.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    func entries(forKey key: String) async throws(DictionaryReadError) -> [Entry]
}
