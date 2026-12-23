import PronounceKit

/// What makes the answer to a hidden line certain (REQ-REV-11): the lists the merge ranks by, and
/// the evaluation set.
internal struct ReviewFacts {
    /// The Census name lists.
    internal let names: NameLists

    /// The word frequency ranks, by search key.
    internal let wordRanks: [String: Int]

    /// The population of each US place of the Census list, by its context.
    internal let placePopulations: [ExactText: Int]

    /// The evaluation set.
    internal let evaluation: [EvaluationItem]

    /// The meaning that surely comes first: an everyday word beside only what is rare, or a large
    /// city beside only small places.
    ///
    /// - Parameter entries: The meanings.
    /// - Returns: Its index, or nil when the order is a matter of judgment.
    internal func certainFirst(of entries: [Entry]) -> Int? {
        everydayWord(in: entries) ?? largeCity(in: entries)
    }

    /// The everyday word among a spelling's meanings, when all the others are rare names or things
    /// with names of their own.
    ///
    /// - Parameter entries: The meanings.
    /// - Returns: Its index, or nil.
    private func everydayWord(in entries: [Entry]) -> Int? {
        guard
            let index = entries.firstIndex(where: { entry in
                entry.kind == .word && entry.context.isEmpty && entry.sense.isEmpty
                    && !SpellingForm.hasCapital(entry.spelling)
            }),
            let rank = wordRanks[SpellingKeys.searchKey(entries[index].spelling)],
            rank <= PipelineConstants.everydayRank
        else {
            return nil
        }
        let others = entries.indices.filter { $0 != index }.map { entries[$0] }
        return others.allSatisfy(isRare) ? index : nil
    }

    /// Whether an everyday word surely comes before an entry.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True for a rare name, and for a thing whose own name is longer and that is no
    ///   large place.
    private func isRare(_ entry: Entry) -> Bool {
        if entry.kind == .name, entry.context.isEmpty {
            return (names.ranks(of: entry.spelling)?.best ?? Int.max)
                >= PipelineConstants.rareNameRank
        }
        return !entry.isPlain
            && SpellingKeys.mergeKey(entry.context) != SpellingKeys.mergeKey(entry.spelling)
            && (placePopulations[ExactText(entry.context)] ?? 0)
                < PipelineConstants.largePlace
    }

    /// The large city among a spelling's meanings, when all are places in the United States and it
    /// is many times larger than each other.
    ///
    /// - Parameter entries: The meanings.
    /// - Returns: Its index, or nil.
    private func largeCity(in entries: [Entry]) -> Int? {
        let sizes = entries.compactMap { entry in
            entry.kind == .place ? placePopulations[ExactText(entry.context)] : nil
        }
        guard sizes.count == entries.count, let largest = sizes.max(),
            largest >= PipelineConstants.largePlace, let index = sizes.firstIndex(of: largest)
        else {
            return nil
        }
        let isLargest = sizes.indices.allSatisfy { other in
            other == index || sizes[other] * PipelineConstants.largePlaceShare <= largest
        }
        return isLargest ? index : nil
    }
}
