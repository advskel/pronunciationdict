import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in reader around another that holds back each full-text read until the test lets it
/// go, so that a newer keystroke can overtake a suggestion search while it reads.
internal actor GatedTextReader: EntryReading {
    /// The reader every read goes to.
    private let base: StubReader

    /// Lets the held read go on.
    private var gate: CheckedContinuation<Void, Never>?

    /// Makes the reader.
    ///
    /// - Parameter base: The reader every read goes to.
    internal init(_ base: StubReader) {
        self.base = base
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

    /// A page of the key list, as the base reader gives it.
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil.
    ///   - limit: The most rows.
    /// - Returns: The rows.
    /// - Throws: The base reader's error, if it has one.
    internal func searchKeys(after key: String?, limit: Int) throws(DictionaryReadError)
        -> [SearchKeyRow]
    {
        try base.searchKeys(after: key, limit: limit)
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

    /// The base reader's full-text matches, after the test lets the read go on; a cancelled
    /// search reads on all the same, as a read under way does.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - limit: The most entries.
    /// - Returns: The matches.
    /// - Throws: The base reader's error, if it has one.
    internal func fullTextMatches(for query: String, limit: Int?)
        async throws(DictionaryReadError) -> [Entry]
    {
        await withCheckedContinuation { continuation in
            gate = continuation
        }
        return try base.fullTextMatches(for: query, limit: limit)
    }

    /// Waits until a full-text read is held, giving up with an issue after a bound (R3-27).
    internal func waitUntilHeld() async {
        await TestWait.until("a full-text read starts") { gate != nil }
    }

    /// Lets the held read go on.
    internal func release() {
        gate?.resume()
        gate = nil
    }
}
