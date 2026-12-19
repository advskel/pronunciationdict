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

    /// The entries for a query: those spelled as typed, ignoring case, first, the ones spelled
    /// exactly as typed before the others of them, then the rest, each group in `sort` order
    /// (REQ-FLOW-4, D-127, D-277).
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

    /// The entries of a key in step 1's order (REQ-FLOW-4, D-277): those spelled exactly as some
    /// text, capitals included; then those spelled so ignoring case; then the rest; each group in
    /// `sort` order.
    ///
    /// The same order picks a base (D-248), a compound's or a name's part, and a correction's
    /// entries. So *start* shows start before START, and START typed in capitals shows START
    /// first.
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
        // D-277: capitals included first, so a capitals-only entry does not hide the plain word.
        let exact = found.filter { $0.spelling == typed }
        let asTyped = found.filter { entry in
            entry.spelling != typed && SpellingKeys.sameIgnoringCase(entry.spelling, typed)
        }
        let others = found.filter { !SpellingKeys.sameIgnoringCase($0.spelling, typed) }
        return exact + asTyped + others
    }
}
