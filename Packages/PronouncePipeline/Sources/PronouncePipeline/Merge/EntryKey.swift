import PronounceKit

/// One search key of an entry, and whether it came from the spelling or the context
/// (REQ-IDX-1, REQ-IDX-4).
internal struct EntryKey: Sendable, Hashable {
    /// The key.
    internal let key: String

    /// Whether it came from the spelling; false for the context and the place alias.
    internal let isFromSpelling: Bool

    /// The keys of an entry, each once, empty ones left out (REQ-IDX-1, REQ-KEY-2).
    ///
    /// The search key and alternate key of the spelling; for an entry with a context the search
    /// key of the context, except a `fiction` entry's, which is only its series (D-395); for a
    /// US place also the key with its postal abbreviation (P-KEY-4, D-114).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: Its keys; a key from both the spelling and the context counts as the
    ///   spelling's.
    internal static func keys(of entry: Entry) -> [Self] {
        var fromSpelling = [SpellingKeys.searchKey(entry.spelling)]
        if let alternate = SpellingKeys.alternateKey(entry.spelling) {
            fromSpelling.append(alternate)
        }
        var fromContext: [String] = []
        if !entry.isPlain {
            fromContext.append(SpellingKeys.searchKey(entry.context))
        }
        if entry.kind == .place, let alias = placeAlias(of: entry.context) {
            fromContext.append(alias)
        }
        var keys: [Self] = []
        let all =
            fromSpelling.map { (text: $0, spelled: true) }
            + fromContext.map { (text: $0, spelled: false) }
        for candidate in all
        where !candidate.text.isEmpty && !keys.contains(where: { $0.key == candidate.text }) {
            keys.append(Self(key: candidate.text, isFromSpelling: candidate.spelled))
        }
        return keys
    }

    /// The key of a US place with its state's postal abbreviation, so "peabody ma" finds
    /// Peabody, Massachusetts (REQ-IDX-1, P-KEY-4, D-114).
    ///
    /// - Parameter context: A place's context.
    /// - Returns: The key, or nil when the context does not end in ", " and a state's name.
    internal static func placeAlias(of context: String) -> String? {
        guard let range = context.range(of: PipelineConstants.regionSeparator, options: .backwards),
            let code = PipelineConstants.postalAbbreviations[String(context[range.upperBound...])]
        else {
            return nil
        }
        return SpellingKeys.searchKey(String(context[..<range.lowerBound]) + code)
    }
}
