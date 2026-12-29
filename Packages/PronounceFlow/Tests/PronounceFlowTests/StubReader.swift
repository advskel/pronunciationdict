import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in for the dictionary's reader, with fixed entries and keys, or a fixed error.
internal struct StubReader: EntryReading {
    /// The entries for each key.
    internal let entriesByKey: [String: [Entry]]

    /// The search keys, in key order.
    internal let keys: [SearchKeyRow]

    /// The rare names' keys, best first.
    internal var rare: [SearchKeyRow] = []

    /// What every full-text read gives.
    internal let fullText: [Entry]

    /// The error every read throws, if any.
    internal let error: DictionaryReadError?

    /// Makes a stub.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - error: The error every read throws, if any.
    ///   - keys: The search keys, in key order.
    ///   - fullText: What every full-text read gives.
    internal init(
        _ entriesByKey: [String: [Entry]],
        error: DictionaryReadError?,
        keys: [SearchKeyRow],
        fullText: [Entry]
    ) {
        self.entriesByKey = entriesByKey
        self.error = error
        self.keys = keys
        self.fullText = fullText
    }

    /// Makes a stub with no search keys and no full-text matches.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - error: The error every read throws, if any.
    internal init(_ entriesByKey: [String: [Entry]], error: DictionaryReadError?) {
        self.init(entriesByKey, error: error, keys: [], fullText: [])
    }

    /// Makes a stub with search keys and no full-text matches.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - error: The error every read throws, if any.
    ///   - keys: The search keys, in key order.
    internal init(
        _ entriesByKey: [String: [Entry]], error: DictionaryReadError?, keys: [SearchKeyRow]
    ) {
        self.init(entriesByKey, error: error, keys: keys, fullText: [])
    }

    /// The entries for a key, or the stub's error.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    /// - Throws: The stub's error, if it has one.
    internal func entries(forKey key: String) throws(DictionaryReadError) -> [Entry] {
        if let error {
            throw error
        }
        return entriesByKey[key] ?? []
    }

    /// No size, so that the key list grows.
    ///
    /// - Returns: A size of nothing.
    internal func keyListSize() -> KeyListSize { KeyListSize() }

    /// A page of the stub's keys after one.
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The stub's error, if it has one.
    internal func searchKeys(after key: String?, limit: Int) throws(DictionaryReadError)
        -> [SearchKeyRow]
    {
        if let error {
            throw error
        }
        let listed = keys.filter(\.isListed)
        return Array(listed.filter { key == nil || $0.key > (key ?? "") }.prefix(limit))
    }

    /// The stub's keys that start with some text, most popular first.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The stub's error, if it has one.
    internal func searchKeys(startingWith prefix: String, limit: Int)
        throws(DictionaryReadError) -> [SearchKeyRow]
    {
        if let error {
            throw error
        }
        let found = keys.filter { $0.key.hasPrefix(prefix) }
        return Array(found.sorted { $0.popularity > $1.popularity }.prefix(limit))
    }

    /// The stub's keys that are not listed and start with some text, most popular first.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The stub's error, if it has one.
    internal func unlistedSearchKeys(startingWith prefix: String, limit: Int)
        throws(DictionaryReadError) -> [SearchKeyRow]
    {
        Array(
            try searchKeys(startingWith: prefix, limit: keys.count).filter { !$0.isListed }
                .prefix(limit))
    }

    /// The rare names' keys that start with some text, or the stub's error.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The stub's error, if it has one.
    internal func rareKeys(startingWith prefix: String, limit: Int) throws(DictionaryReadError)
        -> [SearchKeyRow]
    {
        if let error {
            throw error
        }
        return Array(rare.filter { $0.key.hasPrefix(prefix) }.prefix(limit))
    }

    /// Whether a key that is not listed starts with some text, or the stub's error.
    ///
    /// - Parameter prefix: The text.
    /// - Returns: True when one does.
    /// - Throws: The stub's error, if it has one.
    internal func hasUnlistedKey(startingWith prefix: String) throws(DictionaryReadError) -> Bool {
        let unlisted = try unlistedSearchKeys(startingWith: prefix, limit: 1)
        return try unlisted.isEmpty ? !rareKeys(startingWith: prefix, limit: 1).isEmpty : true
    }

    /// The popularity of one key, listed or not.
    ///
    /// - Parameter key: The key.
    /// - Returns: Its popularity, or nil.
    /// - Throws: The stub's error, if it has one.
    internal func popularity(ofKey key: String) throws(DictionaryReadError) -> Int? {
        if let error {
            throw error
        }
        return keys.first { $0.key == key }?.popularity
    }

    /// The stub's full-text matches, or its error.
    ///
    /// - Parameters:
    ///   - query: The query, which the stub does not read.
    ///   - limit: The most entries.
    /// - Returns: The matches, at most `limit`.
    /// - Throws: The stub's error, if it has one.
    internal func fullTextMatches(for query: String, limit: Int?) throws(DictionaryReadError)
        -> [Entry]
    {
        if let error {
            throw error
        }
        _ = query
        return Array(fullText.prefix(limit ?? fullText.count))
    }
}
