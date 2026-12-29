import PronounceKit
import PronounceStore
import Synchronization

@testable import PronounceFlow

/// A stand-in reader around another whose key list can fail to load, and that counts how often
/// the list's first page is read, for the rules of the key list's load (REQ-SRCH-1, D-278).
internal final class KeyListProbeReader: EntryReading {
    /// The reader every other read goes to.
    private let base: StubReader

    /// Whether a read of the key list's pages fails.
    private let failsKeyList: Bool

    /// A signal each read of the first page waits for, if any.
    private let gate: AsyncStream<Void>?

    /// How often the key list's first page was read.
    private let firstPages = Mutex(0)

    /// The most rows each page read asked for.
    private let limits = Mutex<[Int]>([])

    /// The most entries each full-text read asked for, nil for no limit.
    private let textLimits = Mutex<[Int?]>([])

    /// The most rows each page read asked for, in the reads' order.
    internal var pageLimits: [Int] { limits.withLock { $0 } }

    /// The most entries each full-text read asked for, in the reads' order; nil for no limit
    /// (P-SRCH-14).
    internal var fullTextLimits: [Int?] { textLimits.withLock { $0 } }

    /// How often the key list's first page was read: once for each load.
    internal var loads: Int { firstPages.withLock { $0 } }

    /// Makes the reader.
    ///
    /// - Parameters:
    ///   - base: The reader every other read goes to.
    ///   - failsKeyList: Whether a read of the key list's pages fails.
    ///   - gate: A signal each read of the first page waits for, if any.
    internal init(_ base: StubReader, failsKeyList: Bool, gate: AsyncStream<Void>?) {
        self.base = base
        self.failsKeyList = failsKeyList
        self.gate = gate
    }

    /// The entries for a key, as the base reader gives them.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    /// - Throws: The base reader's error, if it has one.
    internal func entries(forKey key: String) throws(DictionaryReadError) -> [Entry] {
        try base.entries(forKey: key)
    }

    /// No size, so that the key list grows.
    ///
    /// - Returns: A size of nothing.
    internal func keyListSize() -> KeyListSize { KeyListSize() }

    /// A page of the key list, counted, or the failure the test asked for; the first page
    /// waits for the test's signal when there is a gate.
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError.damaged` when the key list is to fail.
    internal func searchKeys(after key: String?, limit: Int) async throws(DictionaryReadError)
        -> [SearchKeyRow]
    {
        limits.withLock { $0.append(limit) }
        if key == nil {
            firstPages.withLock { $0 += 1 }
            if let gate {
                for await _ in gate {
                    break
                }
            }
        }
        if failsKeyList {
            throw .damaged("key list")
        }
        return try base.searchKeys(after: key, limit: limit)
    }

    /// The keys that start with some text, as the base reader gives them.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The base reader's error, if it has one.
    internal func searchKeys(startingWith prefix: String, limit: Int)
        throws(DictionaryReadError) -> [SearchKeyRow]
    {
        try base.searchKeys(startingWith: prefix, limit: limit)
    }

    /// The keys that are not listed, as the base reader gives them.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The base reader's error, if it has one.
    internal func unlistedSearchKeys(startingWith prefix: String, limit: Int)
        throws(DictionaryReadError) -> [SearchKeyRow]
    {
        try base.unlistedSearchKeys(startingWith: prefix, limit: limit)
    }

    /// The rare names' keys that start with some text, as the base reader gives it.
    ///
    /// - Parameters:
    ///   - prefix: The text.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The base reader's error, if it has one.
    internal func rareKeys(startingWith prefix: String, limit: Int) throws(DictionaryReadError)
        -> [SearchKeyRow]
    {
        try base.rareKeys(startingWith: prefix, limit: limit)
    }

    /// Whether a key that is not listed starts with some text, as the base reader gives it.
    ///
    /// - Parameter prefix: The text.
    /// - Returns: True when one does.
    /// - Throws: The base reader's error, if it has one.
    internal func hasUnlistedKey(startingWith prefix: String) throws(DictionaryReadError) -> Bool {
        try base.hasUnlistedKey(startingWith: prefix)
    }

    /// The popularity of one key, as the base reader gives it.
    ///
    /// - Parameter key: The key.
    /// - Returns: Its popularity, or nil.
    /// - Throws: The base reader's error, if it has one.
    internal func popularity(ofKey key: String) throws(DictionaryReadError) -> Int? {
        try base.popularity(ofKey: key)
    }

    /// The full-text matches, as the base reader gives them, and the limit asked for, counted.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - limit: The most entries.
    /// - Returns: The matches.
    /// - Throws: The base reader's error, if it has one.
    internal func fullTextMatches(for query: String, limit: Int?) throws(DictionaryReadError)
        -> [Entry]
    {
        textLimits.withLock { $0.append(limit) }
        return try base.fullTextMatches(for: query, limit: limit)
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
