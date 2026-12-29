import PronounceKit

/// What the report says of the names that were merged in batches and stand in no entry of the
/// merge's result (REQ-OUT-2, REQ-DB-11).
internal struct RareTotals: Sendable, Hashable {
    /// How many names there are, each with one search key.
    internal private(set) var names = 0

    /// Their pronunciations, by label.
    internal private(set) var labels: [String: Int] = [:]

    /// Their pronunciations, by the number of source families that give them.
    internal private(set) var families: [Int: Int] = [:]

    /// Those of their spellings that a test list asks about, in small letters (REQ-OUT-3).
    internal private(set) var tested: Set<String> = []

    /// The native forms left out (REQ-MRG-13).
    internal private(set) var nativesLeftOut = NativeCounts()

    /// Those whose spelling got an accent or lost one (REQ-MRG-8).
    internal private(set) var accents: [AccentChange] = []

    /// How many stand apart from another of their merge key, in capitals only (D-189).
    internal private(set) var capitalsApart = 0

    /// How many are accented spellings that stand apart (D-227).
    internal private(set) var accentsApart = 0

    /// How many answers were left out because nobody ever wrote the name (D-521).
    internal private(set) var unwrittenNamesLeftOut = 0

    /// How many pronunciations the names have.
    internal var pronunciations: Int { labels.values.reduce(0, +) }

    /// Counts nothing.
    internal init() {
        // Every count starts at 0.
    }

    /// Counts a batch.
    ///
    /// - Parameters:
    ///   - merged: What the merge made of it.
    ///   - asked: The spellings that the test lists ask about, in small letters.
    internal init(of merged: MergeResult, asked: Set<String>) {
        names = merged.entries.count
        for item in merged.entries {
            for pronunciation in item.entry.pronunciations {
                labels[pronunciation.label.code, default: 0] += 1
                families[pronunciation.familyCount, default: 0] += 1
            }
            let spelling = item.entry.spelling.lowercased()
            if asked.contains(spelling) {
                tested.insert(spelling)
            }
        }
        nativesLeftOut = merged.nativesLeftOut
        accents = merged.accents
        capitalsApart = merged.capitalsApart
        accentsApart = merged.accentsApart
        unwrittenNamesLeftOut = merged.unwrittenNamesLeftOut
    }

    /// Adds another batch's.
    ///
    /// - Parameter other: The other's.
    internal mutating func add(_ other: Self) {
        names += other.names
        labels.merge(other.labels) { $0 + $1 }
        families.merge(other.families) { $0 + $1 }
        tested.formUnion(other.tested)
        nativesLeftOut.add(other.nativesLeftOut)
        accents += other.accents
        capitalsApart += other.capitalsApart
        accentsApart += other.accentsApart
        unwrittenNamesLeftOut += other.unwrittenNamesLeftOut
    }
}
