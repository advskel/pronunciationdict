import PronounceKit

/// How the merge treats places of one name: US ones by population (REQ-IDX-3, D-362), and AI
/// answers that a source has already (D-352).
extension Merger {
    /// Puts the US places of one spelling in order of population (REQ-IDX-3, D-362).
    ///
    /// The largest comes first, among the positions they hold in `sorts(_:_:)`'s order. A US
    /// place is one the Census list of places has, by its context, "<Spelling>, <State>". A place
    /// the list lacks, such as one outside the United States, or one of another name, such as New
    /// Albany among the Albanys (D-427), keeps its position, and so does every other entry:
    /// "Cambridge" still shows England before Massachusetts, and "St. Paul" shows Minnesota's
    /// capital first among its US places. Places of one population keep their order.
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order but for this.
    ///   - leading: For each entry, whether it is said as the spelling's main meaning, which
    ///     keeps it before the others (D-420).
    ///   - populations: Each listed place's population, by its context.
    internal static func orderPlacesByPopulation(
        _ entries: inout [Entry], leading: [Bool], populations: [ExactText: Int]
    ) {
        guard !populations.isEmpty else {
            return
        }
        var start = entries.startIndex
        while start < entries.endIndex {
            let spelling = ExactText(entries[start].spelling)
            var end = start + 1
            while end < entries.endIndex, entries[end].kind == entries[start].kind,
                ExactText(entries[end].spelling) == spelling, leading[end] == leading[start]
            {
                end += 1
            }
            if entries[start].kind == .place, end - start > 1 {
                let name = entries[start].spelling + PipelineConstants.regionSeparator
                let listed = (start..<end).filter { index in
                    entries[index].context.hasPrefix(name)
                        && populations[ExactText(entries[index].context)] != nil
                }
                // Only the run: a copy of every entry for each name made the build minutes longer.
                let run = Array(entries[start..<end])
                let size = { [start] (index: Int) in
                    populations[ExactText(run[index - start].context)] ?? 0
                }
                // Places of one population keep their order: the sort compares slots last.
                let largestFirst = listed.sorted { one, other in
                    size(one) != size(other) ? size(one) > size(other) : one < other
                }
                let ordered = largestFirst.map { [start] index in run[index - start] }
                for (slot, entry) in zip(listed, ordered) {
                    entries[slot] = entry
                }
            }
            start = end
        }
    }

    /// The population of each place of the Census list by the context a place entry has,
    /// "<Name>, <State>" (D-362); of two places with one context, the larger.
    ///
    /// - Parameter places: The list's places.
    /// - Returns: Their populations.
    internal static func populations(of places: [PlaceList.Place]) -> [ExactText: Int] {
        Dictionary(
            places.map { place in
                (
                    ExactText(place.name + PipelineConstants.regionSeparator + place.state),
                    place.population
                )
            },
            uniquingKeysWith: max)
    }

    /// The records without the AI place answers whose context is a place's that another source
    /// gives with an American pronunciation (D-352).
    ///
    /// An AI answer never hides a sourced pronunciation of the same place: Wikipedia stores
    /// *New Melle, Missouri* as *Melle*, so the AI's *New Melle* with that context is left out,
    /// whatever its spelling.
    ///
    /// - Parameter records: Every source's records.
    /// - Returns: The records kept, in their order.
    internal static func withoutHiddenPlaces(_ records: [SourcedRecord]) -> [SourcedRecord] {
        let generated = PipelineConstants.generated
        let sourcedPlaces = Set(
            records.filter { sourced in
                sourced.source != generated && sourced.record.kind == .place
                    && sourced.record.pronunciations.contains(where: \.language.isAmericanEnglish)
            }
            .map { ExactText($0.record.context) })
        return records.filter { sourced in
            sourced.source != generated || sourced.record.kind != .place
                || !sourcedPlaces.contains(ExactText(sourced.record.context))
        }
    }
}
