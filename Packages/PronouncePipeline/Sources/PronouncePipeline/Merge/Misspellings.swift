import PronounceKit
import PronounceStore

/// The spellings that are only a misspelling of another word, which get no entry (REQ-MRG-17,
/// D-538).
///
/// The word that one stands for is found by it instead: "rendevous" shows *rendezvous*.
internal struct Misspellings: Sendable {
    /// No misspellings.
    internal static let empty = Self(words: [:])

    /// The sources whose names are those of real people, places, and things as they spell them.
    private static let sourcesOfNames: Set<SourceCode> = [
        PipelineConstants.override, PipelineConstants.sayHow, PipelineConstants.voa,
        PipelineConstants.wikipedia,
    ]

    /// The spellings, as Wiktionary writes them, each with the word it stands for, or no text.
    internal let words: [ExactText: String]

    /// Takes the misspellings out of the entries.
    ///
    /// - Parameters:
    ///   - drafts: The entries, before the category step.
    ///   - names: The name lists.
    /// - Returns: The spellings taken out, in the entries' order.
    internal func remove(from drafts: inout [EntryDraft], names: NameLists) -> [String] {
        let wrong = drafts.map { contains($0.entry, names: names) }
        let spellings = zip(drafts, wrong).filter(\.1).map(\.0.entry.spelling)
        drafts = zip(drafts, wrong).filter { !$0.1 }.map(\.0)
        return spellings
    }

    /// Takes the misspellings out of the entries, once more: the category pass and the review give
    /// a name with the same letters a further meaning (*Suprise*, a surname, and *suprise*).
    ///
    /// - Parameters:
    ///   - entries: The entries after the review.
    ///   - names: The name lists.
    /// - Returns: The spellings taken out, in the entries' order.
    internal func remove(from entries: inout [Entry], names: NameLists) -> [String] {
        let wrong = entries.filter { contains($0, names: names) }.map(\.spelling)
        entries.removeAll { contains($0, names: names) }
        return wrong
    }

    /// Whether an entry is a misspelling.
    ///
    /// A clipped word (*'til*) is none, nor is a name that a name list has, nor what a guide or an
    /// article says: *Haris* is a slip for Harris to Wiktionary, and a name.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - names: The name lists.
    /// - Returns: True when it gets no entry.
    private func contains(_ entry: Entry, names: NameLists) -> Bool {
        guard !isPossessive(entry) else {
            return true
        }
        guard words[ExactText(entry.spelling)] != nil,
            !ShortenedSpelling.isPossessiveOrClipped(entry.spelling)
        else {
            return false
        }
        let sources = Set(entry.pronunciations.flatMap(\.sources))
        return entry.context.isEmpty && sources.isDisjoint(with: Self.sourcesOfNames)
            && (entry.kind == .word || names.ranks(of: entry.spelling) == nil)
    }

    /// Whether an entry is the possessive of a misspelled word: *goverment's*.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    private func isPossessive(_ entry: Entry) -> Bool {
        guard entry.kind == .word, SpellingKeys.isPossessive(entry.spelling),
            let end = entry.spelling.lastIndex(where: SpellingKeys.isApostrophe)
        else {
            return false
        }
        return words[ExactText(String(entry.spelling[..<end]))] != nil
            && !entry.pronunciations.contains { $0.sources.contains(PipelineConstants.override) }
    }

    /// Lets each misspelling taken out find the word that it stands for.
    ///
    /// It does so where nothing else has its search key. A suggestion shows the word, and slips
    /// are not compared with the key.
    ///
    /// - Parameters:
    ///   - spellings: The misspellings taken out.
    ///   - result: The merge's result.
    /// - Returns: The result with the keys.
    internal func finding(_ spellings: [String], in result: MergeResult) -> MergeResult {
        var known = Set(result.searchKeys.map(\.key))
        var added: [ExactText: [String]] = [:]
        for spelling in spellings {
            let key = SpellingKeys.searchKey(spelling)
            if let word = words[ExactText(spelling)], known.insert(key).inserted {
                added[ExactText(word), default: []].append(key)
            }
        }
        var rows: [SearchKeyRow] = []
        let popularity = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.popularity) })
        var result = result
        result.entries = result.entries.map { indexed in
            let word = indexed.entry.spelling
            guard indexed.entry.context.isEmpty, let keys = added[ExactText(word)] else {
                return indexed
            }
            for key in keys where !rows.contains(where: { $0.key == key }) {
                let figure = popularity[SpellingKeys.searchKey(word)] ?? 1
                rows.append(
                    SearchKeyRow(key: key, popularity: figure, display: word, isListed: false))
            }
            return IndexedEntry(
                entry: indexed.entry, sort: indexed.sort, keys: indexed.keys + keys)
        }
        result.searchKeys = (result.searchKeys + rows)
            .sorted { $0.key.precedesInCodePoints($1.key) }
        result.misspellings = spellings
        return result
    }
}
