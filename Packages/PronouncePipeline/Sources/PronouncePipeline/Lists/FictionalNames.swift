import Foundation
import PronounceKit

/// The fictional names of D-403: Wikidata's, by the universe each is from, its Pokémon species,
/// the names listed by hand, and MTGJSON's.
internal struct FictionalNames: Sendable {
    /// The card types of MTGJSON's answer.
    private struct CardTypes: Decodable {
        /// The types, by name.
        let data: [String: CardType]
    }

    /// One card type.
    private struct CardType: Decodable {
        /// Its subtypes.
        let subTypes: [String]
    }

    /// The header of the names listed by hand.
    private static let header = ["name", "series"]

    /// The names in the order they are asked: Wikidata's in the most Wikipedia editions first,
    /// then those listed by hand, then MTGJSON's; each name of a series once.
    internal let names: [FictionalName]

    /// The lines `gaps` offers: one for each word of each name, with the series as its context
    /// and, for a name of several words, the whole name as its detail (D-403).
    internal var lines: [GapLine] {
        names.flatMap { name in
            let words = name.text.split(separator: " ").map { Self.word(String($0)) }
            let detail = words.count > 1 ? name.text : ""
            return words.filter { $0.count >= PipelineConstants.fictionalWordFewestLetters }
                .map { GapLine(spelling: $0, context: name.series, detail: detail) }
        }
    }

    /// Each one-word name known widely enough to be a meaning of a spelling the dictionary already
    /// has, by merge key; of two, the one asked first (REQ-CAT-7, P-CAT-6).
    internal var known: [ExactText: FictionalName] {
        var first: [ExactText: FictionalName] = [:]
        for name in names
        where !name.series.isEmpty && !name.text.contains(" ")
            && (name.isSpecies || name.editions >= PipelineConstants.knownFictionEditions)
        {
            let key = ExactText(SpellingKeys.mergeKey(name.text))
            first[key] = first[key] ?? name
        }
        return first
    }

    /// Joins the lists.
    ///
    /// - Parameters:
    ///   - universes: Wikidata's items with a universe.
    ///   - species: Wikidata's Pokémon species.
    ///   - listed: The names listed by hand.
    ///   - magic: MTGJSON's names.
    ///   - series: The series table.
    internal init(
        universes: [WikidataRows.Row],
        species: [WikidataRows.Row],
        listed: [FictionalName],
        magic: [FictionalName],
        series: FictionalSeries
    ) {
        var wikidata = universes.compactMap { row in Self.name(of: row, series: series) }
        wikidata += species.compactMap { row in
            Self.cleaned(row.label).map { text in
                FictionalName(
                    text: text,
                    series: PipelineConstants.pokemonSeries,
                    editions: row.count,
                    isSpecies: true
                )
            }
        }
        wikidata.sort { first, second in
            if first.editions != second.editions {
                return first.editions > second.editions
            }
            return first.text == second.text
                ? (first.series, second.isSpecies ? 1 : 0) < (
                    second.series, first.isSpecies ? 1 : 0
                )
                : first.text.precedesInCodePoints(second.text)
        }
        var seen: Set<[ExactText]> = []
        names = (wikidata + listed + magic).filter { name in
            seen.insert([ExactText(name.text), ExactText(name.series)]).inserted
        }
    }

    /// A word of a name as it is asked: without punctuation at its ends, and in a longer name
    /// without a possessive's ending, which the lookup adds (REQ-WF-2): *Historia's child* asks
    /// *Historia*.
    ///
    /// - Parameter word: The word.
    /// - Returns: The word to ask.
    private static func word(_ word: String) -> String {
        let bare = SpellingKeys.withoutIgnoredEnd(
            word.trimmingCharacters(in: .punctuationCharacters))
        return SpellingKeys.endsInPossessive(bare)
            ? String(bare.dropLast(PipelineConstants.possessiveEndingLetters)) : bare
    }

    /// The name of one of Wikidata's items with a universe, or nil when it does not count.
    ///
    /// - Parameters:
    ///   - row: The item.
    ///   - series: The series table.
    /// - Returns: The name.
    private static func name(of row: WikidataRows.Row, series: FictionalSeries) -> FictionalName? {
        guard let universe = row.universe, let text = cleaned(row.label) else {
            return nil
        }
        let (title, scope) = series.series(of: universe)
        switch scope {
        case .nothing:
            return nil

        case .known, .myth:
            guard row.count >= PipelineConstants.fictionalNameEditions else {
                return nil
            }

        case .every:
            break
        }
        return FictionalName(
            text: text,
            series: scope == .myth ? "" : title,
            editions: row.count,
            isSpecies: false
        )
    }

    /// A label cleaned as D-389's are, or nil when it is left out.
    ///
    /// - Parameter label: The label.
    /// - Returns: The name.
    private static func cleaned(_ label: String) -> String? {
        LabelList.cleanedLabel(label, droppingEndings: [])
    }

    /// Reads the names listed by hand: tab-separated text with the header `name`, `series`.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - file: The file's path, for errors.
    /// - Returns: The names, those a label could not be left out.
    /// - Throws: `PipelineError.unreadableFile` for a line that is not a row.
    internal static func listed(_ text: String, file: String) throws(PipelineError)
        -> [FictionalName]
    {
        var listed: [FictionalName] = []
        for (index, line) in text.split(whereSeparator: \.isNewline).enumerated() {
            let cells = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map(String.init)
            if index == 0, cells == header {
                continue
            }
            guard index > 0, cells.count == header.count, !cells.contains(""),
                let name = cleaned(cells[0])
            else {
                throw .unreadableFile(file: file, reason: "line \(index + 1) is not a name")
            }
            listed.append(
                FictionalName(text: name, series: cells[1], editions: 0, isSpecies: false))
        }
        return listed
    }

    /// Reads MTGJSON's card types: the subtypes of planes, planeswalkers, and creatures.
    ///
    /// - Parameters:
    ///   - data: The file's bytes, JSON.
    ///   - file: The file's path, for errors.
    /// - Returns: The names.
    /// - Throws: `PipelineError.unreadableFile` when it is not MTGJSON's file.
    internal static func magic(_ data: Data, file: String) throws(PipelineError) -> [FictionalName]
    {
        guard let types = try? JSONDecoder().decode(CardTypes.self, from: data) else {
            throw .unreadableFile(file: file, reason: "not MTGJSON's card types")
        }
        return PipelineConstants.magicTypes.flatMap { types.data[$0]?.subTypes ?? [] }
            .compactMap(cleaned)
            .map { text in
                FictionalName(
                    text: text,
                    series: PipelineConstants.magicSeries,
                    editions: 0,
                    isSpecies: false
                )
            }
    }

    /// Reads every list.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The names.
    /// - Throws: `PipelineError` when a file is missing, unreadable, or not the manifest's.
    internal static func read(root: URL, manifest: Manifest) throws(PipelineError) -> Self {
        let rows = { (code: SourceCode) throws(PipelineError) in
            let file = try RawFile.read(code.rawValue, root: root, manifest: manifest)
            return try WikidataRows.read(file.bytes, file: file.path).rows
        }
        let types = try RawFile.read(
            PipelineConstants.mtgjsonTypes.rawValue, root: root, manifest: manifest)
        return Self(
            universes: try rows(PipelineConstants.wikidataUniverses),
            species: try rows(PipelineConstants.wikidataPokemon),
            listed: try listed(
                try text(PipelineConstants.fictionalNamesPath, root: root),
                file: PipelineConstants.fictionalNamesPath),
            magic: try magic(types.bytes, file: types.path),
            series: try FictionalSeries(
                text: try text(PipelineConstants.seriesTablePath, root: root),
                file: PipelineConstants.seriesTablePath)
        )
    }

    /// Reads a file of the repository as text.
    ///
    /// - Parameters:
    ///   - path: The path from the repository's folder.
    ///   - root: The repository's folder.
    /// - Returns: The text.
    /// - Throws: `PipelineError.missingInput` when it is missing or not UTF-8.
    private static func text(_ path: String, root: URL) throws(PipelineError) -> String {
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return text
    }
}
