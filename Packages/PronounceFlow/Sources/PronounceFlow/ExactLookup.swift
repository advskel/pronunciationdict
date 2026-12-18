import Foundation
import PronounceKit
import PronounceStore

/// Step 1 of the lookup flow: the entries with the query's search key (`07` §1, REQ-FLOW-4).
public struct ExactLookup: Sendable {
    /// Where the entries are read.
    private let reader: any EntryReading

    /// Makes the step.
    ///
    /// - Parameter reader: Where the entries are read.
    public init(reader: any EntryReading) {
        self.reader = reader
    }

    /// The entries for a query: those spelled as typed, ignoring case, first, then the rest,
    /// each group in `sort` order (REQ-FLOW-4, D-127).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The entries; none for a query whose search key is empty (REQ-FLOW-2).
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    public func entries(for query: String) async throws(DictionaryReadError) -> [Entry] {
        let key = SpellingKeys.searchKey(query)
        guard !key.isEmpty else {
            return []
        }
        return try await entries(forKey: key, typed: query)
    }

    /// The entries of a key, those spelled as some text first, ignoring case, then the rest,
    /// each group in `sort` order (REQ-FLOW-4): step 1's order, also for a base (D-248) and a
    /// correction.
    ///
    /// - Parameters:
    ///   - key: The search key.
    ///   - text: The text the spellings are compared with.
    /// - Returns: The entries, in order.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func entries(forKey key: String, typed text: String) async throws(DictionaryReadError)
        -> [Entry]
    {
        let found = try await reader.entries(forKey: key)
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let asTyped = found.filter { SpellingKeys.sameIgnoringCase($0.spelling, typed) }
        let others = found.filter { !SpellingKeys.sameIgnoringCase($0.spelling, typed) }
        return asTyped + others
    }
}
