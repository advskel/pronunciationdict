import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in reader whose read of one key fails, so that a later step's read fails while the
/// earlier steps' reads succeed (REQ-UI-16, D-366).
internal struct KeyFailingReader: EntryReading {
    /// The entries for each key.
    private let entriesByKey: [String: [Entry]]

    /// The search keys the key list loads, in code-point order; none unless a test gives them.
    private let keys: [SearchKeyRow]

    /// The key whose read fails.
    private let failingKey: String

    /// The error that read throws.
    private let error: DictionaryReadError

    /// Makes the reader.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - failingKey: The key whose read fails.
    ///   - error: The error that read throws.
    internal init(
        _ entriesByKey: [String: [Entry]], failing failingKey: String, error: DictionaryReadError
    ) {
        self.init(entriesByKey, keys: [], failing: failingKey, error: error)
    }

    /// Makes the reader with search keys for the key list, which a compound needs (D-278).
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - keys: The search keys, in code-point order.
    ///   - failingKey: The key whose read fails.
    ///   - error: The error that read throws.
    internal init(
        _ entriesByKey: [String: [Entry]],
        keys: [SearchKeyRow],
        failing failingKey: String,
        error: DictionaryReadError
    ) {
        self.entriesByKey = entriesByKey
        self.keys = keys
        self.failingKey = failingKey
        self.error = error
    }

    /// The entries for a key, or the error for the failing key.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    /// - Throws: The reader's error for the failing key.
    internal func entries(forKey key: String) throws(DictionaryReadError) -> [Entry] {
        guard key != failingKey else {
            throw error
        }
        return entriesByKey[key] ?? []
    }

    /// No size, so that the key list grows.
    ///
    /// - Returns: A size of nothing.
    internal func keyListSize() -> KeyListSize { KeyListSize() }

    /// The reader's search keys after a key, in pages.
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil for the first page.
    ///   - limit: The most keys to give.
    /// - Returns: The keys.
    internal func searchKeys(after key: String?, limit: Int) -> [SearchKeyRow] {
        Array(keys.filter { row in key.map { row.key > $0 } ?? true }.prefix(limit))
    }

    /// No keys.
    ///
    /// - Returns: None.
    internal func searchKeys(startingWith _: String, limit _: Int) -> [SearchKeyRow] {
        []
    }

    /// No keys.
    ///
    /// - Returns: None.
    internal func unlistedSearchKeys(startingWith _: String, limit _: Int) -> [SearchKeyRow] {
        []
    }

    /// No rare names.
    ///
    /// - Returns: None.
    internal func rareKeys(startingWith _: String, limit _: Int) -> [SearchKeyRow] {
        []
    }

    /// No keys that are not listed.
    ///
    /// - Returns: False.
    internal func hasUnlistedKey(startingWith _: String) -> Bool {
        false
    }

    /// No popularity.
    ///
    /// - Returns: Nil.
    internal func popularity(ofKey _: String) -> Int? {
        nil
    }

    /// No full-text matches.
    ///
    /// - Returns: None.
    internal func fullTextMatches(for _: String, limit _: Int?) -> [Entry] {
        []
    }
}
