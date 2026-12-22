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

    /// The places of entries in step 1's order (REQ-FLOW-4, D-277): those spelled exactly as some
    /// text, capitals included; then those spelled so ignoring case; then the rest; each group in
    /// the order given.
    ///
    /// The order places a result's cards (REQ-UI-9) and picks a base (D-248) and a compound's or
    /// a name's part. So *start* shows start before START, and START typed in capitals shows
    /// START first.
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - text: The text the spellings are compared with; spaces at its ends do not count.
    /// - Returns: The entries' places, from 0, in step 1's order.
    internal static func order(of entries: [Entry], typed text: String) -> [Int] {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // D-277: capitals included first, so a capitals-only entry does not hide the plain word.
        let exact = entries.indices.filter { entries[$0].spelling == typed }
        let asTyped = entries.indices.filter { index in
            let spelling = entries[index].spelling
            return spelling != typed && SpellingKeys.sameIgnoringCase(spelling, typed)
        }
        let first = Set(exact + asTyped)
        return exact + asTyped + entries.indices.filter { !first.contains($0) }
    }

    /// The entries for a query, in `sort` order, as a result's cards take them (REQ-READ-1,
    /// REQ-UI-9).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The entries; none for a query whose search key is empty (REQ-FLOW-2).
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    public func sortedEntries(for query: String) async throws(DictionaryReadError) -> [Entry] {
        let key = SpellingKeys.searchKey(query)
        guard !key.isEmpty else {
            return []
        }
        return try await reader.entries(forKey: key)
    }

    /// The entries for a query in step 1's order, which picks a base and a name's part
    /// (REQ-FLOW-4, D-127, D-277).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The entries; none for a query whose search key is empty (REQ-FLOW-2).
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    public func entries(for query: String) async throws(DictionaryReadError) -> [Entry] {
        let found = try await sortedEntries(for: query)
        return Self.order(of: found, typed: query).map { found[$0] }
    }

    /// The entries of a key in step 1's order for a text, which picks a compound's part
    /// (REQ-FLOW-4, D-277).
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
        return Self.order(of: found, typed: text).map { found[$0] }
    }
}
