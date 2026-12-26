import PronounceKit
import PronounceStore

/// The suggestions for the text typed so far (`07` §2, REQ-SRCH-1, REQ-SRCH-2, D-235, D-237).
internal struct SuggestionSearch: Sendable {
    /// Where the dictionary is read.
    private let reader: any EntryReading

    /// The key list, or nil while it loads.
    private let keyList: LoadedKeyList?

    /// Makes a search.
    ///
    /// - Parameters:
    ///   - reader: Where the dictionary is read.
    ///   - keyList: The key list, or nil while it loads.
    internal init(reader: any EntryReading, keyList: LoadedKeyList?) {
        self.reader = reader
        self.keyList = keyList
    }

    /// Texts with each repeat after the first left out (D-237).
    ///
    /// - Parameter texts: The texts.
    /// - Returns: The texts, each once, in their order.
    private static func distinct(_ texts: [String]) -> [String] {
        var seen: Set<String> = []
        return texts.filter { seen.insert($0).inserted }
    }

    /// The texts to suggest, up to P-SRCH-2, each once (REQ-SRCH-2).
    ///
    /// With the key list loaded: the keys that start with the text, those of the list and those
    /// only the dictionary has, ranked together (D-404); then, for two or more words,
    /// the full-text matches, which count as exact (D-237); then the rare names that start with it
    /// (REQ-DB-11); then the keys within the allowed edits. Before it is loaded, only the keys that
    /// start with the text, read from the dictionary (REQ-SRCH-1, D-235).
    ///
    /// - Parameter text: What the user typed.
    /// - Returns: The texts, best first; none for a text whose search key is empty.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func suggestions(for text: String) async throws(DictionaryReadError) -> [String] {
        let key = SpellingKeys.searchKey(text)
        guard !key.isEmpty else {
            return []
        }
        let count = FlowConstants.suggestionCount
        guard let matcher = keyList?.matcher else {
            // Room for repeats, which the read cannot leave out.
            let rows = try await reader.searchKeys(startingWith: key, limit: count + count)
            return Array(Self.distinct(rows.map(\.display)).prefix(count))
        }
        // D-404: the list leaves out rare names and words only the AI answers give, so they are
        // read; with room for repeats, which the read cannot leave out.
        let unlisted = try await reader.unlistedSearchKeys(
            startingWith: key, limit: count + count)
        var texts = PrefixKey.texts(
            of: matcher.prefixKeys(of: text, count: count)
                + unlisted.map { row in
                    PrefixKey(key: row.key, popularity: row.popularity, text: row.display)
                },
            count: count
        )
        if texts.count < count, SpellingKeys.tokens(text).count > 1 {
            // Room for the texts already listed and for repeats among the matches.
            let entries = try await reader.fullTextMatches(
                for: text, limit: count + texts.count + count)
            // D-423: a fictional entry's context is its series, which names something else.
            let shown = entries.map { $0.isPlain ? $0.spelling : $0.context }
            texts = Array(Self.distinct(texts + shown).prefix(count))
        }
        if texts.count < count {
            // With room for the texts already listed, which the read cannot leave out.
            let rare = try await reader.rareKeys(startingWith: key, limit: count)
            texts = Array(Self.distinct(texts + rare.map(\.display)).prefix(count))
        }
        if texts.count < count, !Task.isCancelled {
            texts += matcher.typoMatches(of: text, count: count - texts.count, skipping: Set(texts))
                .map(\.text)
        }
        return texts
    }
}
