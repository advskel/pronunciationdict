import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in reader that holds back the read of one key until the test lets it go, so that a
/// later lookup can end first.
internal actor GatedReader: EntryReading {
    /// The entries for each key.
    private let entriesByKey: [String: [Entry]]

    /// The search keys the key list loads, in code-point order; none unless a test gives them.
    private let keys: [SearchKeyRow]

    /// The key whose read waits.
    private let heldKey: String

    /// Lets the held read go on.
    private var gate: CheckedContinuation<Void, Never>?

    /// Whether the held read has started.
    private var started = false

    /// Makes the reader.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - heldKey: The key whose read waits.
    internal init(_ entriesByKey: [String: [Entry]], holding heldKey: String) {
        self.init(entriesByKey, keys: [], holding: heldKey)
    }

    /// Makes the reader with search keys for the key list, which a compound needs (D-278).
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - keys: The search keys, in code-point order.
    ///   - heldKey: The key whose read waits.
    internal init(_ entriesByKey: [String: [Entry]], keys: [SearchKeyRow], holding heldKey: String)
    {
        self.entriesByKey = entriesByKey
        self.keys = keys
        self.heldKey = heldKey
    }

    /// The entries for a key, after the test lets the held key's read go on.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    internal func entries(forKey key: String) async -> [Entry] {
        if key == heldKey {
            started = true
            await withCheckedContinuation { continuation in
                gate = continuation
            }
        }
        return entriesByKey[key] ?? []
    }

    /// Waits until the held read has started, giving up with an issue after a bound, so that
    /// a test whose rule broke fails instead of waiting for good (R3-27).
    internal func waitUntilHeld() async {
        await TestWait.until("the held read starts") { started }
    }

    /// Lets the held read go on.
    internal func release() {
        gate?.resume()
        gate = nil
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
