import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in reader whose full-text read matches as the dictionary's does: every word of the
/// query must start a word of an entry's spelling or context (REQ-READ-3).
internal struct WordPrefixReader: EntryReading {
    /// The search keys, in key order.
    internal let keys: [SearchKeyRow]

    /// The entries the full-text read looks through, in `sort` order.
    internal let entries: [Entry]

    /// The entries for a key: none, since the stand-in serves only steps that match words.
    ///
    /// - Parameter key: The key, which the stand-in does not read.
    /// - Returns: No entries.
    internal func entries(forKey key: String) -> [Entry] {
        _ = key
        return []
    }

    /// No size, so that the key list grows.
    ///
    /// - Returns: A size of nothing.
    internal func keyListSize() -> KeyListSize { KeyListSize() }

    /// A page of the keys after one.
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    internal func searchKeys(after key: String?, limit: Int) -> [SearchKeyRow] {
        Array(keys.filter { key == nil || $0.key > (key ?? "") }.prefix(limit))
    }

    /// The keys that start with some text, most popular first.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    internal func searchKeys(startingWith prefix: String, limit: Int) -> [SearchKeyRow] {
        let found = keys.filter { $0.key.hasPrefix(prefix) }
        return Array(found.sorted { $0.popularity > $1.popularity }.prefix(limit))
    }

    /// The keys that are not listed and start with some text, most popular first.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    internal func unlistedSearchKeys(startingWith prefix: String, limit: Int) -> [SearchKeyRow] {
        Array(
            searchKeys(startingWith: prefix, limit: keys.count).filter { !$0.isListed }.prefix(
                limit))
    }

    /// The rare names' keys that start with some text, of which this one has none.
    ///
    /// - Returns: None.
    internal func rareKeys(startingWith _: String, limit _: Int)
        -> [SearchKeyRow]
    {
        []
    }

    /// Whether a key that is not listed starts with some text, of which this one has none.
    ///
    /// - Parameter prefix: The text.
    /// - Returns: True when one does.
    internal func hasUnlistedKey(startingWith prefix: String) -> Bool {
        !unlistedSearchKeys(startingWith: prefix, limit: 1).isEmpty
    }

    /// The popularity of one key, listed or not.
    ///
    /// - Parameter key: The key.
    /// - Returns: Its popularity, or nil.
    internal func popularity(ofKey key: String) -> Int? {
        keys.first { $0.key == key }?.popularity
    }

    /// The entries in which every word of a query starts a word of the spelling or the context.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - limit: The most entries.
    /// - Returns: The matches, in the entries' order.
    internal func fullTextMatches(for query: String, limit: Int?) -> [Entry] {
        let words = SpellingKeys.tokens(query)
        guard !words.isEmpty else {
            return []
        }
        let found = entries.filter { entry in
            let held = SpellingKeys.tokens(entry.spelling) + SpellingKeys.tokens(entry.context)
            return words.allSatisfy { word in held.contains { $0.hasPrefix(word) } }
        }
        return Array(found.prefix(limit ?? found.count))
    }
}
