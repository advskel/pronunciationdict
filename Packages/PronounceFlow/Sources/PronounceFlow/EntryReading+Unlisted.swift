import PronounceKit
import PronounceStore

/// What the lookup asks of the keys the in-memory key list does not have (D-404).
extension EntryReading {
    /// Whether a word is, or starts, a key the key list does not have, so that the lookup takes
    /// it as known (REQ-SRCH-4, D-285, D-404).
    ///
    /// - Parameter word: A word of a query, as typed.
    /// - Returns: True when a key that is not listed starts with its search key.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func startsUnlistedKey(_ word: String) async throws(DictionaryReadError) -> Bool {
        let key = SpellingKeys.searchKey(word)
        return try await !unlistedSearchKeys(startingWith: key, limit: 1).isEmpty
    }
}
