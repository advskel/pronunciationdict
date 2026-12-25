import Foundation
import PronounceKit

/// The lines each list of P-GEN-5 offers, most popular first, before `GapFilter` (REQ-GEN-1).
internal struct ListSource {
    /// The repository's folder.
    private let root: URL

    /// The manifest.
    private let manifest: Manifest

    /// The headwords, empty when no file was given (D-446).
    private let headwords: HeadwordList

    /// Makes the source.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - headwords: The headwords, which come from outside the repository (D-446).
    /// - Throws: `PipelineError` when the manifest cannot be read.
    internal init(root: URL, headwords: HeadwordList) throws(PipelineError) {
        self.root = root
        self.headwords = headwords
        manifest = try Manifest.read(root: root)
    }

    /// A name list's names, by rank, written with REQ-MRG-8's name capitals (D-323).
    ///
    /// - Parameter list: The list read.
    /// - Returns: The lines.
    internal static func nameLines(_ list: NameList) -> [GapLine] {
        list.names.enumerated()
            .sorted { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }
            .map { GapLine(spelling: NameCapitals.capitalized($0.element.name.lowercased())) }
    }

    /// A list's lines.
    ///
    /// - Parameter list: The list.
    /// - Returns: Its lines, most popular first.
    /// - Throws: `PipelineError` when its file is missing, unreadable, or not the manifest's.
    internal func lines(of list: GapList) throws(PipelineError) -> [GapLine] {
        switch list {
        case .places:
            // D-315: the Census Bureau's city and town estimates, largest population first.
            let file = try RawFile.read(
                PipelineConstants.usPlaces.rawValue, root: root, manifest: manifest)
            return try PlaceList.read(file.bytes, file: file.path).places.map { place in
                GapLine(
                    spelling: place.name,
                    context: place.name + PipelineConstants.regionSeparator + place.state)
            }

        case .surnames:
            return Self.nameLines(
                try ImportRunner(root: root).nameList(
                    PipelineConstants.censusLastNames.rawValue, manifest: manifest))

        case .givenNames:
            return Self.nameLines(
                try ImportRunner(root: root).nameList(
                    PipelineConstants.censusFirstNames.rawValue, manifest: manifest))

        case .words:
            // P-GEN-7: wordfreq's most frequent words, in its order.
            let file = try RawFile.read(
                PipelineConstants.wordFrequency.rawValue, root: root, manifest: manifest)
            return try WordFrequencyList.read(file.bytes, file: file.path).words
                .prefix(PipelineConstants.frequentWordsConsidered)
                .map { GapLine(spelling: $0) }

        case .drugs:
            // D-386: the words of the FDA's approved drugs, in the most products first.
            let file = try RawFile.read(
                PipelineConstants.drugsAtFDA.rawValue, root: root, manifest: manifest)
            return try DrugList.read(file.bytes, file: file.path).words
                .map { GapLine(spelling: $0) }

        case .brands, .features, .food, .fiction, .notableNames:
            return try wikidataLines(of: list)

        case .fictionalNames:
            // D-403: each word of each name, with its series.
            return try FictionalNames.read(root: root, manifest: manifest).lines

        case .headwords:
            // D-446: in the file's order.
            return headwords.lines

        case .worldNames:
            // D-470: well-known people's names first, then the most borne, then Wiktionary's.
            return try WorldNames(root: root, manifest: manifest).lines
        }
    }

    /// A list's lines, with what the filter has to know of them: the names from around the world
    /// that people bear (D-470).
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - gaps: The filter.
    /// - Returns: The list's lines, those to ask first in front.
    /// - Throws: `PipelineError` when a file is missing, unreadable, or not the manifest's.
    internal func lines(of list: GapList, for gaps: inout GapFilter) throws(PipelineError)
        -> [GapLine]
    {
        guard list == .worldNames else {
            return try lines(of: list)
        }
        let names = try WorldNames(root: root, manifest: manifest)
        gaps.borneNames = names.borne
        return names.lines
    }

    /// The lines of a list of Wikidata's: the brands and D-389's lists, the most Wikipedia editions
    /// or articles first.
    ///
    /// - Parameter list: One of those lists.
    /// - Returns: Its lines.
    /// - Throws: `PipelineError` when its file is missing, unreadable, or not the manifest's.
    private func wikidataLines(of list: GapList) throws(PipelineError) -> [GapLine] {
        switch list {
        case .brands:
            // D-386: Wikidata's brands and businesses, the most Wikipedia editions first.
            let file = try RawFile.read(
                PipelineConstants.wikidataBrands.rawValue, root: root, manifest: manifest)
            return try BrandList.read(file.bytes, file: file.path).brands
                .map { GapLine(spelling: $0.name) }

        case .features:
            // D-389: Wikidata's US features, the most Wikipedia editions first, each with its
            // label and state as its context.
            let file = try RawFile.read(
                PipelineConstants.wikidataUSFeatures.rawValue, root: root, manifest: manifest)
            return try FeatureList.read(file.bytes, file: file.path).features
                .map { GapLine(spelling: $0.name, context: $0.context) }

        case .food:
            return try labelLines(
                PipelineConstants.wikidataFood,
                droppingEndings: PipelineConstants.foodDroppedEndings)

        default:
            return try labelLines(
                list == .fiction
                    ? PipelineConstants.wikidataFiction : PipelineConstants.wikidataNames,
                droppingEndings: [])
        }
    }

    /// The lines of one of D-389's lists of labels, the highest count first.
    ///
    /// - Parameters:
    ///   - code: The list's source code.
    ///   - endings: The words, in small letters, a label loses at its end.
    /// - Returns: The lines.
    /// - Throws: `PipelineError` when the list's file is missing, unreadable, or not the
    ///   manifest's.
    private func labelLines(_ code: SourceCode, droppingEndings endings: Set<String>)
        throws(PipelineError) -> [GapLine]
    {
        let file = try RawFile.read(code.rawValue, root: root, manifest: manifest)
        return try LabelList.read(file.bytes, file: file.path, droppingEndings: endings).labels
            .map { GapLine(spelling: $0.name) }
    }
}
