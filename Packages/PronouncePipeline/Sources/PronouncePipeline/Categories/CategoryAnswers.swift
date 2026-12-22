import Foundation

/// The accepted answers of the category pass, from `data/categories/` (REQ-CAT-2).
internal struct CategoryAnswers: Sendable {
    /// No answers.
    internal static let empty = Self(spellings: [], topics: [], series: [:])

    /// The answers for spellings, by merge key.
    private let bySpelling: [ExactText: SpellingCategories]

    /// The answers for `topic` entries.
    private let byTopic: [TopicID: TopicCategory]

    /// The one name of each series written in another way (REQ-CAT-6).
    private let seriesNames: [String: String]

    /// Indexes answers.
    ///
    /// - Parameters:
    ///   - spellings: The answers for spellings; of two with one key, the later.
    ///   - topics: The answers for topics; of two for one entry, the later.
    ///   - series: The one name of each series written in another way (REQ-CAT-6).
    internal init(
        spellings: [SpellingCategories], topics: [TopicCategory], series: [String: String]
    ) {
        seriesNames = series
        let spellingPairs = spellings.map { answer in
            let meanings = answer.meanings.map { meaning in
                CategoryMeaning(
                    kind: meaning.kind,
                    ipa: meaning.ipa,
                    detail: meaning.detail,
                    series: meaning.series.map { series[$0] ?? $0 },
                    spelling: meaning.spelling
                )
            }
            return (
                ExactText(answer.key),
                SpellingCategories(key: answer.key, spelling: answer.spelling, meanings: meanings)
            )
        }
        bySpelling = Dictionary(spellingPairs) { _, later in later }
        let topicPairs = topics.map { answer in
            (
                answer.topic,
                TopicCategory(
                    spelling: answer.spelling,
                    context: answer.context,
                    kind: answer.kind,
                    series: answer.series.map { series[$0] ?? $0 },
                    written: answer.written
                )
            )
        }
        byTopic = Dictionary(topicPairs) { _, later in later }
    }

    /// Reads the accepted answers: the files `spellings-<n>.jsonl` and `topics-<n>.jsonl` of a
    /// folder, and the series' names beside them (REQ-CAT-2, REQ-CAT-6).
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/categories/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        var names: [(chunk: CategoryChunkName, file: String)] = []
        for file in files where file.hasSuffix("." + PipelineConstants.recordsExtension) {
            let stem = String(file.dropLast(PipelineConstants.recordsExtension.count + 1))
            if let chunk = CategoryChunkName(stem) {
                names.append((chunk, file))
            }
        }
        var spellings: [SpellingCategories] = []
        var topics: [TopicCategory] = []
        for (chunk, file) in names.sorted(by: { $0.chunk < $1.chunk }) {
            let url = folder.appendingPathComponent(file)
            switch chunk.list {
            case .spellings:
                spellings += try CategoryLines.read(url, path: "\(path)/\(file)")

            case .topicEntries:
                topics += try CategoryLines.read(url, path: "\(path)/\(file)")
            }
        }
        return Self(
            spellings: spellings,
            topics: topics,
            series: try CategoryLines.series(
                folder.appendingPathComponent(PipelineConstants.seriesFile),
                path: "\(path)/\(PipelineConstants.seriesFile)")
        )
    }

    /// The one name of a series, which the lists of fictional names may write in another way
    /// too (REQ-CAT-6, D-423).
    ///
    /// - Parameter series: The series as written.
    /// - Returns: Its name.
    internal func seriesName(of series: String) -> String {
        seriesNames[series] ?? series
    }

    /// The answer for a spelling.
    ///
    /// - Parameter mergeKey: Its merge key.
    /// - Returns: The answer, or nil.
    internal func spelling(_ mergeKey: String) -> SpellingCategories? {
        bySpelling[ExactText(mergeKey)]
    }

    /// The answer for a `topic` entry.
    ///
    /// - Parameter topic: What names it.
    /// - Returns: The answer, or nil.
    internal func topic(_ topic: TopicID) -> TopicCategory? {
        byTopic[topic]
    }
}
