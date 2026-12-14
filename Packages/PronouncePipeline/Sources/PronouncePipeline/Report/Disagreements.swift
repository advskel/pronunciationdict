import PronounceKit
import PronounceStore

/// The entries where the sources disagree (REQ-OUT-2, D-118): those whose first `en-US`
/// pronunciation does not come from every source family that gives the entry an `en-US`
/// pronunciation.
internal struct Disagreements {
    /// One disagreement: the entry, the first pronunciation's best family, and the families it
    /// lacks.
    internal struct Item {
        /// The entry.
        internal let entry: IndexedEntry

        /// The family of the first pronunciation's highest-ranked source.
        internal let family: String

        /// The families that give the entry another pronunciation and not the first.
        internal let lacking: [String]
    }

    /// How many the report lists.
    private static let listed = 100

    /// Every disagreement, in `sort` order.
    internal let items: [Item]

    /// The count of disagreements for each pair of families: the first pronunciation's best
    /// family, then a family it lacks.
    internal var countsByPair: [(pair: String, count: Int)] {
        var counts: [String: Int] = [:]
        for item in items {
            for family in item.lacking {
                counts["\(item.family) first, \(family) lacking", default: 0] += 1
            }
        }
        return counts.sorted { $0.key.precedesInCodePoints($1.key) }.map { ($0.key, $0.value) }
    }

    /// Finds the disagreements among the merged entries.
    ///
    /// - Parameter entries: The merged entries.
    internal init(entries: [IndexedEntry]) {
        items = entries.compactMap { indexed in
            let american = indexed.entry.pronunciations.filter { $0.language == .americanEnglish }
            guard let first = american.first else {
                return nil
            }
            let all = Set(american.flatMap(\.sources).map(Self.family))
            let firstFamilies = Set(first.sources.map(Self.family))
            let lacking = all.subtracting(firstFamilies).sorted()
            guard !lacking.isEmpty else {
                return nil
            }
            let best = first.sources.min { Self.rank($0) < Self.rank($1) }.map(Self.family) ?? ""
            return Item(entry: indexed, family: best, lacking: lacking)
        }
    }

    /// The family of a source (P-SRC).
    ///
    /// - Parameter source: The source.
    /// - Returns: Its family.
    private static func family(_ source: SourceCode) -> String {
        PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue
    }

    /// The rank of a source (P-SRC); a source P-SRC lacks ranks last.
    ///
    /// - Parameter source: The source.
    /// - Returns: Its rank.
    private static func rank(_ source: SourceCode) -> Int {
        PipelineConstants.sourceProfiles[source]?.rank ?? Int.max
    }

    /// One disagreement as a line of the full list, separated by tabs: the spelling, the kind,
    /// the context, and each pronunciation with its sources.
    ///
    /// - Parameter item: The disagreement.
    /// - Returns: The line.
    internal static func line(_ item: Item) -> String {
        let entry = item.entry.entry
        let prons = entry.pronunciations.map { pron in
            "\(pron.ipa) (\(pron.sources.map(\.rawValue).joined(separator: ", ")))"
        }
        return [entry.spelling, entry.kind.code, entry.context, prons.joined(separator: "; ")]
            .joined(separator: "\t")
    }

    /// The disagreements the report lists: those whose spelling's key is most popular, then in
    /// `sort` order (D-118).
    ///
    /// - Parameter popularity: Each search key's popularity.
    /// - Returns: At most 100 disagreements.
    internal func mostPopular(_ popularity: [String: Int]) -> [Item] {
        let figure = { (item: Item) in
            popularity[SpellingKeys.searchKey(item.entry.entry.spelling)] ?? 0
        }
        let ordered = items.sorted { first, second in
            let one = figure(first)
            let two = figure(second)
            return one != two ? one > two : first.entry.sort < second.entry.sort
        }
        return Array(ordered.prefix(Self.listed))
    }
}
