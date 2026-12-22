// `log10` comes from Darwin, and the file does not compile without the import. SwiftLint's
// analyzer takes it for an unused one all the same.
internal import Darwin  // swiftlint:disable:this unused_import
import PronounceKit

/// The popularity figures of keys (REQ-IDX-2, P-SRCH-7, D-32).
internal enum Popularity {
    /// The figure of a rank in a frequency list: 255 − 42 × log10(rank), rounded, at least 1.
    ///
    /// - Parameter rank: The rank, 1 or more.
    /// - Returns: The figure, from 1 to 255.
    internal static func figure(rank: Int) -> Int {
        let raw =
            PipelineConstants.topPopularity
            - PipelineConstants.popularityPerDecade * log10(Double(max(rank, 1)))
        return max(PipelineConstants.lowestPopularity, Int(raw.rounded()))
    }

    /// An entry's figure (REQ-IDX-2, D-398, D-423): the better name-list rank for a `name`
    /// (D-113); the word-frequency rank for any other plain entry, whatever its kind; the fixed
    /// figure for any other entry with a context, and for a sourced `fiction` entry whose
    /// spelling has no rank; and 1 with no data.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - names: The name lists.
    ///   - wordRanks: The word frequency ranks, by search key, from wordfreq's list (D-115).
    /// - Returns: The figure.
    internal static func figure(
        of entry: Entry, names: NameLists, wordRanks: [String: Int]
    ) -> Int {
        let rank: Int?
        if entry.kind == .name {
            rank = names.ranks(of: entry.spelling)?.best
        } else if entry.isPlain {
            rank = wordRanks[SpellingKeys.searchKey(entry.spelling)]
        } else {
            return PipelineConstants.specificPopularity
        }
        let isSourcedFiction = entry.kind == .fiction && !entry.isGeneratedOnly
        return rank.map(figure(rank:))
            ?? (isSourcedFiction
                ? PipelineConstants.specificPopularity : PipelineConstants.lowestPopularity)
    }

    /// The figure of each search key of some entries: the highest of its entries'
    /// (REQ-IDX-2).
    ///
    /// - Parameters:
    ///   - drafts: The entries.
    ///   - names: The name lists.
    ///   - wordRanks: The word frequency ranks.
    /// - Returns: The figures, by search key.
    internal static func figures(
        of drafts: [EntryDraft], names: NameLists, wordRanks: [String: Int]
    ) -> [String: Int] {
        var figures: [String: Int] = [:]
        for draft in drafts {
            let figure = figure(of: draft.entry, names: names, wordRanks: wordRanks)
            for key in EntryKey.keys(of: draft.entry) {
                figures[key.key] = max(figures[key.key] ?? figure, figure)
            }
        }
        return figures
    }

    /// The most popular search keys, which the category pass is asked about whatever their kind
    /// (P-CAT-1); of keys with one figure, the first in code-point order.
    ///
    /// - Parameter figures: The figures, by search key.
    /// - Returns: The keys.
    internal static func mostPopular(_ figures: [String: Int]) -> Set<String> {
        let ordered = figures.sorted { first, second in
            first.value != second.value
                ? first.value > second.value : first.key.precedesInCodePoints(second.key)
        }
        return Set(ordered.prefix(PipelineConstants.popularSpellingsAsked).map(\.key))
    }
}
