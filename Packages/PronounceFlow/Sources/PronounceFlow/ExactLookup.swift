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
        let found = try await reader.entries(forKey: key)
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let asTyped = found.filter { SpellingKeys.sameIgnoringCase($0.spelling, typed) }
        let others = found.filter { !SpellingKeys.sameIgnoringCase($0.spelling, typed) }
        return asTyped + others
    }
}
