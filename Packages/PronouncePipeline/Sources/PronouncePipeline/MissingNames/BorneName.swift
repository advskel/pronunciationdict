/// A name the dictionary may lack, with what the sources know of its bearers (D-494).
internal struct BorneName: Sendable {
    /// Its spelling with the most bearers.
    internal private(set) var spelling: String

    /// The bearers of that spelling.
    private var spellingPeople: Int

    /// What the sources count, for all its spellings together.
    internal private(set) var count: NameTally.Count

    /// The countries with the most bearers: at most P-GEN-13's number, and only one when it has
    /// more than three times those of the next.
    internal var mainCountries: [String] {
        let real = count.countries.filter { $0.key != WorldCountries.noCountry }
        let sorted = real.sorted { one, other in
            one.value == other.value
                ? one.key.precedesInCodePoints(other.key) : one.value > other.value
        }
        guard let first = sorted.first else {
            return []
        }
        return sorted.prefix(PipelineConstants.directCountries)
            .filter { $0.value * PipelineConstants.directCountryShare >= first.value }
            .map(\.key)
    }

    /// Makes a name from the first spelling read.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - count: What a source counts for it.
    internal init(spelling: String, count: NameTally.Count) {
        self.spelling = spelling
        spellingPeople = count.people
        self.count = count
    }

    /// Adds a spelling of the same name.
    ///
    /// - Parameters:
    ///   - other: What a source counts for it.
    ///   - written: The spelling.
    internal mutating func add(_ other: NameTally.Count, spelled written: String) {
        count.add(other)
        if other.people > spellingPeople
            || (other.people == spellingPeople && written.precedesInCodePoints(spelling))
        {
            spelling = written
            spellingPeople = other.people
        }
    }
}
