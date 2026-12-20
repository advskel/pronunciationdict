import Foundation

/// The list of US places that `gaps` reads: the Census Bureau's city and town population
/// estimates, cleaned and ordered from the largest population down (D-315, D-323).
internal struct PlaceList: Equatable {
    /// One place of the list.
    internal struct Place: Equatable {
        /// The place's name, without its type word (D-323).
        internal let name: String

        /// The state's full name.
        internal let state: String

        /// The latest population estimate.
        internal let population: Int
    }

    /// The column of the summary level.
    private static let levelColumn = "SUMLEV"

    /// The column of the functional status.
    private static let statusColumn = "FUNCSTAT"

    /// The column of the place's legal name.
    private static let nameColumn = "NAME"

    /// The column of the state's name.
    private static let stateColumn = "STNAME"

    /// The column of the population estimate of 2025, the file's latest (D-315).
    private static let populationColumn = "POPESTIMATE2025"

    /// The places, largest population first; of two as large, by name, then state, in
    /// code-point order (REQ-PIPE-2).
    internal let places: [Place]

    /// Reads the Census file (D-315).
    ///
    /// - Parameters:
    ///   - data: The file's bytes, in Latin-1 (D-323).
    ///   - file: The file's path, for errors.
    /// - Returns: The list.
    /// - Throws: `PipelineError.unreadableFile` when the file is not a table with the columns
    ///   needed or a population is not a whole number.
    internal static func read(_ data: Data, file: String) throws(PipelineError) -> Self {
        guard let text = String(data: data, encoding: .isoLatin1) else {
            throw .unreadableFile(file: file, reason: "not Latin-1")
        }
        let table = try CSVTable(text, file: file)
        let header = table.header
        guard let level = header.firstIndex(of: levelColumn),
            let status = header.firstIndex(of: statusColumn),
            let nameIndex = header.firstIndex(of: nameColumn),
            let stateIndex = header.firstIndex(of: stateColumn),
            let populationIndex = header.firstIndex(of: populationColumn)
        else {
            throw .unreadableFile(file: file, reason: "a column of D-315 is missing")
        }
        var best: [String: Place] = [:]
        for row in table.rows
        where PipelineConstants.placeSummaryLevels.contains(row[level])
            && row[status] == PipelineConstants.activeStatus
        {
            let state = row[stateIndex]
            guard let name = cleanedName(row[nameIndex], state: state) else {
                continue
            }
            guard let population = Int(row[populationIndex]) else {
                throw .unreadableFile(
                    file: file, reason: "the population of \(row[nameIndex]) is not a number")
            }
            // D-315: a name and state that appear twice are listed once, at the larger
            // population.
            let key = name + "\n" + state
            if let kept = best[key], kept.population >= population {
                continue
            }
            best[key] = Place(name: name, state: state, population: population)
        }
        return Self(places: best.values.sorted(by: precedes))
    }

    /// A Census place's name as the list gives it, or nil when it is skipped (D-323).
    ///
    /// The type word at its end is dropped (a charter township's two words, D-325, and a city
    /// and borough's three, D-326), and a Massachusetts town's extra "Town"; a common name in
    /// brackets is the name (D-325); a consolidated government's remainder or name, or a name
    /// with a comma, a slash, or a digit, is skipped.
    ///
    /// - Parameters:
    ///   - legal: The name as the file has it, such as "Weymouth Town city".
    ///   - state: The state's name.
    /// - Returns: The cleaned name, such as *Weymouth*, or nil.
    internal static func cleanedName(_ legal: String, state: String) -> String? {
        if legal.contains(PipelineConstants.balanceMark) || legal.contains(where: \.isNumber)
            || legal.contains(where: PipelineConstants.skippedPlaceCharacters.contains)
            || legal.contains(PipelineConstants.governmentWord)
            || PipelineConstants.consolidatedEndings.contains(where: legal.hasSuffix)
        {
            return nil
        }
        let brackets = PipelineConstants.commonNameBrackets
        if let open = legal.firstIndex(of: brackets.open),
            let close = legal[open...].firstIndex(of: brackets.close)
        {
            // D-325: a common name in brackets is the name listed.
            let common = legal[legal.index(after: open)..<close]
            return common.isEmpty ? nil : String(common)
        }
        var words = legal.split(separator: " ").map(String.init)
        if words.count > 1, let last = words.last,
            PipelineConstants.placeTypeWords.contains(last)
        {
            words.removeLast()
            // D-325: a Michigan charter township loses both words.
            if words.count > 1, words.last == PipelineConstants.charterWord {
                words.removeLast()
            }
            // D-326: an Alaska city and borough loses the whole phrase.
            let cityAnd = PipelineConstants.cityAndWords
            if words.count > cityAnd.count, Array(words.suffix(cityAnd.count)) == cityAnd {
                words.removeLast(cityAnd.count)
            }
        }
        // D-323: a Massachusetts town's legal name ends in an extra "Town" after its type word.
        if words.count > 1, words.last == PipelineConstants.extraTownWord,
            state == PipelineConstants.extraTownWordState
        {
            words.removeLast()
        }
        let name = words.joined(separator: " ")
        return name.isEmpty ? nil : name
    }

    /// Whether one place comes before another in the list.
    ///
    /// - Parameters:
    ///   - first: One place.
    ///   - second: Another.
    /// - Returns: True when `first` comes first.
    private static func precedes(_ first: Place, _ second: Place) -> Bool {
        if first.population != second.population {
            return first.population > second.population
        }
        if first.name != second.name {
            return first.name.precedesInCodePoints(second.name)
        }
        return first.state.precedesInCodePoints(second.state)
    }
}
