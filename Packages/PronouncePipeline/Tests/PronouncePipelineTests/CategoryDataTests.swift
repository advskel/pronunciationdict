import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the accepted answers of the category pass, `data/categories/`, and of the two tables
/// of fictional names, as they are in git (REQ-CAT-2, REQ-CAT-6, D-403, D-406, R6-22).
///
/// `check-categories` tests an answer once, when its chunk is accepted; these read the files
/// again, since one may be corrected by hand.
internal struct CategoryDataTests {
    /// The repository's folder.
    private static let root = EvaluationTests.repository

    /// The folder's files that are not chunks.
    private static let otherFiles: Set<String> = [
        PipelineConstants.generatedLog, PipelineConstants.generatorInstructions,
        PipelineConstants.seriesFile,
    ]

    /// The folder.
    private static var folder: URL {
        root.appendingPathComponent(PipelineConstants.categoriesFolder)
    }

    /// Reads the answers of every chunk of a list.
    ///
    /// - Parameter list: The list.
    /// - Returns: Each chunk's name with its answers.
    /// - Throws: An error when a file is no chunk of answers.
    private static func chunks<Answer: Decodable>(of list: CategoryQuestion.List) throws
        -> [(name: String, answers: [Answer])]
    {
        try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { !otherFiles.contains($0) }
            .compactMap { file in
                let stem = file.replacingOccurrences(
                    of: "." + PipelineConstants.recordsExtension, with: "")
                let name = try #require(CategoryChunkName(stem), "\(file)")
                guard name.list == list else {
                    return nil
                }
                let url = folder.appendingPathComponent(file)
                return (stem, try CategoryLines.read(url, path: file))
            }
    }

    /// Whether a meaning follows the rules of an accepted answer.
    ///
    /// - Parameters:
    ///   - code: Its kind's code.
    ///   - series: Its series.
    ///   - detail: Its description.
    /// - Returns: True when it does.
    private static func isValid(kind code: String, series: String?, detail: String?) -> Bool {
        guard let kind = EntryKind(code: code), kind != .topic else {
            return false
        }
        // D-406: the AI pass describes no person; a word's and a name's descriptions go too.
        let isBare = kind == .person || kind == .word || kind == .name
        return (kind == .fiction) == (series?.isEmpty == false) && (!isBare || detail == nil)
            && detail?.isEmpty != true
            && (detail?.count ?? 1) <= PipelineConstants.longestCategoryDetail
    }

    @Test
    internal func `REQ-CAT-2 every accepted answer has kinds, series, and sounds that are valid`()
        throws
    {
        var keys: Set<String> = []
        for chunk in try Self.chunks(of: .spellings)
            as [(name: String, answers: [SpellingCategories])]
        {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                #expect(keys.insert(answer.key).inserted, "\(place) is answered twice")
                #expect(SpellingKeys.mergeKey(answer.spelling) == answer.key, "\(place)")
                #expect(
                    (1...PipelineConstants.mostMeanings).contains(answer.meanings.count),
                    "\(place)")
                for meaning in answer.meanings {
                    #expect(
                        Self.isValid(
                            kind: meaning.kindCode, series: meaning.series, detail: meaning.detail),
                        "\(place)")
                    #expect(AmericanIPA.isValid(meaning.ipa), "\(place)")
                }
            }
        }
        var topics: Set<TopicID> = []
        for chunk in try Self.chunks(of: .topicEntries)
            as [(name: String, answers: [TopicCategory])]
        {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.context)"
                #expect(topics.insert(answer.topic).inserted, "\(place) is answered twice")
                #expect(
                    Self.isValid(kind: answer.kindCode, series: answer.series, detail: nil),
                    "\(place)")
            }
        }
    }

    @Test
    internal func `REQ-CAT-6 every chunk is in the log once, with as many answers`() throws {
        let log = try String(
            contentsOf: Self.folder.appendingPathComponent(PipelineConstants.generatedLog),
            encoding: .utf8)
        let lines = try log.split(separator: "\n").map { line in
            try JSONDecoder().decode(CategoryLogLine.self, from: Data(line.utf8))
        }
        let spellings: [(name: String, answers: [SpellingCategories])] =
            try Self.chunks(of: .spellings)
        let topics: [(name: String, answers: [TopicCategory])] = try Self.chunks(of: .topicEntries)
        let counts = Dictionary(
            uniqueKeysWithValues: spellings.map { ($0.name, $0.answers.count) }
                + topics.map { ($0.name, $0.answers.count) })
        #expect(lines.count == counts.count)
        for line in lines {
            #expect(counts[line.chunk] == line.kept, "\(line.chunk)")
            // P-CAT-4.
            #expect(line.right >= PipelineConstants.categoryFewestRight, "\(line.chunk)")
        }
    }

    @Test
    internal func `REQ-CAT-6 no series is written in two ways`() throws {
        let answers = try CategoryAnswers.read(
            folder: Self.folder, path: PipelineConstants.categoriesFolder)
        var given: Set<String> = []
        let spellings: [(name: String, answers: [SpellingCategories])] =
            try Self.chunks(of: .spellings)
        given.formUnion(spellings.flatMap(\.answers).flatMap(\.meanings).compactMap(\.series))
        let topics: [(name: String, answers: [TopicCategory])] = try Self.chunks(of: .topicEntries)
        given.formUnion(topics.flatMap(\.answers).compactMap(\.series))
        // The series the fictional names were asked with, from the lists.
        for chunk in try AcceptedChunks.read(root: Self.root).chunks
        where chunk.name.list == .fictionalNames {
            given.formUnion(chunk.records.map(\.context).filter { !$0.isEmpty })
        }
        var written: [String: String] = [:]
        for series in Set(given.map(answers.seriesName)).sorted() {
            // "Inheritance Cycle" and "The Inheritance Cycle" would be two series on two cards.
            let key = SpellingKeys.searchKey(
                series.hasPrefix("The ") ? String(series.dropFirst("The ".count)) : series)
            #expect(written[key] == nil, "\(series) and \(written[key] ?? "")")
            written[key] = series
        }
        #expect(written.count > 100)
    }

    @Test
    internal func `D-403 the two tables of fictional names can be read`() throws {
        let text = { (path: String) in
            try String(contentsOf: Self.root.appendingPathComponent(path), encoding: .utf8)
        }
        let series = try FictionalSeries(
            text: try text(PipelineConstants.seriesTablePath),
            file: PipelineConstants.seriesTablePath)
        #expect(series.series(of: "Pokémon universe").series == "Pokémon")
        let names = try FictionalNames.listed(
            try text(PipelineConstants.fictionalNamesPath),
            file: PipelineConstants.fictionalNamesPath)
        #expect(names.count > 3_000)
        #expect(names.allSatisfy { !$0.text.isEmpty && !$0.series.isEmpty })
    }
}
