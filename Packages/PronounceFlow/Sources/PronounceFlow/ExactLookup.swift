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

    /// The entries of a key that answer a text: when the text is typed without a possessive's
    /// apostrophe, and an entry is spelled without one too, the bare possessives are left out,
    /// which share the key only because it drops the apostrophe (REQ-FLOW-10, D-424).
    ///
    /// So *months* does not show *months'* beside itself, and *alzheimers*, which nothing else
    /// answers, shows *Alzheimer's*.
    ///
    /// - Parameters:
    ///   - entries: The entries of the key.
    ///   - text: The text as typed, or a correction's.
    /// - Returns: The entries, in the order given.
    internal static func answering(_ entries: [Entry], typed text: String) -> [Entry] {
        guard !SpellingKeys.isPossessive(SpellingKeys.withoutIgnoredEnd(text)),
            entries.contains(where: { !SpellingKeys.isPossessive($0.spelling) })
        else {
            return entries
        }
        return entries.filter { !$0.isBarePossessive }
    }

    /// The entries for a query, in `sort` order, as a result's cards and a phrase's words take
    /// them (REQ-READ-1, REQ-FLOW-10, REQ-UI-9, REQ-WF-5).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The entries; none for a query whose search key is empty (REQ-FLOW-2).
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    public func sortedEntries(for query: String) async throws(DictionaryReadError) -> [Entry] {
        let key = SpellingKeys.searchKey(query)
        guard !key.isEmpty else {
            return []
        }
        return Self.answering(try await reader.entries(forKey: key), typed: query)
    }

    /// The entries for a query in step 1's order, which picks a base (REQ-FLOW-4,
    /// D-127, D-277).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The entries; none for a query whose search key is empty (REQ-FLOW-2).
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    public func entries(for query: String) async throws(DictionaryReadError) -> [Entry] {
        let found = try await sortedEntries(for: query)
        return EntryOrder.places(of: found, typed: query).map { found[$0] }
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
        return EntryOrder.places(of: found, typed: text).map { found[$0] }
    }
}
