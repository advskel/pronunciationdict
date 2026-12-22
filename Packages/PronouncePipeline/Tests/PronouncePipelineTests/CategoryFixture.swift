import PronounceKit

@testable import PronouncePipeline

/// Merges with answers of the category pass, for the step's tests (REQ-CAT).
internal enum CategoryFixture {
    /// The answers and the evidence of a merge; none unless given.
    internal struct Given {
        /// The answers for spellings.
        internal var spellings: [SpellingCategories] = []

        /// The answers for topics.
        internal var topics: [TopicCategory] = []

        /// What is known beyond the entries.
        internal var evidence = CategoryEvidence()
    }

    /// Merges records with answers and evidence.
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - given: The answers and the evidence.
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the merge fails.
    internal static func merge(_ records: [SourcedRecord], _ given: Given) throws(PipelineError)
        -> MergeResult
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.categories = CategoryAnswers(
            spellings: given.spellings,
            topics: given.topics,
            series: ["Tolkien's legendarium": "Middle-earth"]
        )
        merger.evidence = given.evidence
        return try merger.merge(records)
    }

    /// Merges records with an answer for one spelling.
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - spelling: The spelling with the answer's capitals.
    ///   - meanings: Its meanings.
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the merge fails.
    internal static func merge(
        _ records: [SourcedRecord], _ spelling: String, _ meanings: [CategoryMeaning]
    ) throws(PipelineError) -> MergeResult {
        let answer = SpellingCategories(
            key: SpellingKeys.mergeKey(spelling), spelling: spelling, meanings: meanings)
        return try merge(records, Given(spellings: [answer]))
    }

    /// One meaning of an answer, with nothing but its kind and its sound.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - ipa: The pronunciation.
    /// - Returns: The meaning.
    internal static func meaning(_ kind: EntryKind, _ ipa: String) -> CategoryMeaning {
        CategoryMeaning(kind: kind, ipa: ipa, detail: nil, series: nil, spelling: nil)
    }

    /// One meaning of an answer, with a description.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - ipa: The pronunciation.
    ///   - detail: The description.
    /// - Returns: The meaning.
    internal static func meaning(_ kind: EntryKind, _ ipa: String, detail: String)
        -> CategoryMeaning
    {
        CategoryMeaning(kind: kind, ipa: ipa, detail: detail, series: nil, spelling: nil)
    }

    /// One meaning of an answer with capitals of its own.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - ipa: The pronunciation.
    ///   - spelling: The spelling with this meaning's capitals.
    /// - Returns: The meaning.
    internal static func meaning(_ kind: EntryKind, _ ipa: String, spelling: String)
        -> CategoryMeaning
    {
        CategoryMeaning(kind: kind, ipa: ipa, detail: nil, series: nil, spelling: spelling)
    }

    /// A `fiction` meaning of an answer.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - series: The series.
    /// - Returns: The meaning.
    internal static func fiction(_ ipa: String, series: String) -> CategoryMeaning {
        CategoryMeaning(kind: .fiction, ipa: ipa, detail: nil, series: series, spelling: nil)
    }

    /// An answer for a topic, whose capitals are its title's.
    ///
    /// - Parameters:
    ///   - spelling: The entry's spelling.
    ///   - context: The entry's context.
    ///   - kind: The kind.
    /// - Returns: The answer.
    internal static func topic(_ spelling: String, _ context: String, _ kind: EntryKind)
        -> TopicCategory
    {
        TopicCategory(
            spelling: spelling, context: context, kind: kind, series: nil, written: nil)
    }

    /// Fictional names as the lists give them, each with articles in as many editions as make it
    /// known (P-CAT-6), by merge key.
    ///
    /// - Parameter names: Each name with its series.
    /// - Returns: The names.
    internal static func fictionalNames(_ names: [(String, String)]) -> [ExactText: FictionalName] {
        Dictionary(
            uniqueKeysWithValues: names.map { name, series in
                (
                    ExactText(SpellingKeys.mergeKey(name)),
                    FictionalName(
                        text: name,
                        series: series,
                        editions: PipelineConstants.knownFictionEditions,
                        isSpecies: false
                    )
                )
            })
    }

    /// Each entry of a result as "Spelling: kind, context, detail", in `sort` order.
    ///
    /// - Parameter result: The result.
    /// - Returns: The lines.
    internal static func lines(_ result: MergeResult) -> [String] {
        result.entries.map(\.entry).map { entry in
            "\(entry.spelling): \(entry.kind.code)"
                + (entry.context.isEmpty ? "" : ", \(entry.context)")
                + (entry.detail.map { ", \($0)" } ?? "") + (entry.isDetailFromAI ? " (AI)" : "")
        }
    }
}
