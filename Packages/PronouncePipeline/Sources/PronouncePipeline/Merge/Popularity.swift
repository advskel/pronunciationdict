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

    /// An entry's figure: the word-frequency rank for a `word`, the better name-list rank for a
    /// `name` (D-113), and the fixed figure for a specific entry; 1 with no data.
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
        switch entry.kind {
        case .word:
            rank = wordRanks[SpellingKeys.searchKey(entry.spelling)]

        case .name:
            rank = names.ranks(of: entry.spelling)?.best

        case .place, .person, .organization, .topic:
            return PipelineConstants.specificPopularity
        }
        return rank.map(figure(rank:)) ?? PipelineConstants.lowestPopularity
    }
}
