import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Hand-written records and name lists for the merge's tests (`05` §4, §5).
internal enum MergeFixture {
    /// Name lists, ranked in order: JORDAN, ONEAL, RIVERS, KOCH, PEABODY, ALLS, OBRIEN, and
    /// POLISH as surnames; MARY, JORDAN, and SAOIRSE as given names.
    ///
    /// A Misaki gold name in a test is in one of them unless the test is about one that is not
    /// (D-131).
    internal static let names = NameLists(
        surnames: ranked([
            "JORDAN", "ONEAL", "RIVERS", "KOCH", "PEABODY", "ALLS", "OBRIEN", "POLISH",
        ]),
        givenNames: ranked(["MARY", "JORDAN", "SAOIRSE"])
    )

    /// Gives names ranks in their order, from 1.
    ///
    /// - Parameter names: The names.
    /// - Returns: The list's entries.
    internal static func ranked(_ names: [String]) -> [NameListEntry] {
        names.enumerated().map { NameListEntry(name: $1, rank: $0 + 1) }
    }

    /// Gives a record its source.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - record: The record.
    /// - Returns: The sourced record.
    internal static func make(_ source: String, _ record: Record) -> SourcedRecord {
        SourcedRecord(
            source: SourceCode(rawValue: source),
            record: record,
            isNativeForm: source == PipelineConstants.wikidata.rawValue
        )
    }

    /// Makes a `word` record of untagged pronunciations.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - ipa: The pronunciations.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func word(
        _ source: String, _ spelling: String, _ ipa: [String]
    ) throws -> SourcedRecord {
        try specific(source, spelling, .word, ipa, context: "")
    }

    /// Makes a `name` record of untagged pronunciations.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - ipa: The pronunciations.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func name(
        _ source: String, _ spelling: String, _ ipa: [String]
    ) throws -> SourcedRecord {
        try specific(source, spelling, .name, ipa, context: "")
    }

    /// Makes a record of a specific kind, with its context.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipa: The pronunciations.
    ///   - context: The context.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func specific(
        _ source: String, _ spelling: String, _ kind: EntryKind, _ ipa: [String], context: String
    ) throws -> SourcedRecord {
        let pronunciations = ipa.map { RecordPronunciation(ipa: $0) }
        let record = try Record(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: context,
            detail: nil,
            isFromOverrideList: source == SourceCode.override.rawValue
        )
        return make(source, record)
    }

    /// Makes a record of a Wikipedia article with a detail, said ˈdʒɔɹdən.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - detail: The detail.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func article(
        _ spelling: String, _ kind: EntryKind, context: String, detail: String
    ) throws -> SourcedRecord {
        make(
            PipelineConstants.wikipedia.rawValue,
            try Record(
                spelling: spelling,
                kind: kind,
                pronunciations: [RecordPronunciation(ipa: "ˈdʒɔɹdən")],
                context: context,
                detail: detail,
                isFromOverrideList: false
            ))
    }

    /// Makes one draft of records that give the same entry, one pronunciation each.
    ///
    /// - Parameter records: The records, at least one.
    /// - Returns: The draft.
    /// - Throws: An error when a record has no profile or an entry breaks a rule.
    internal static func draft(_ records: [SourcedRecord]) throws -> EntryDraft {
        let units = try records.map { sourced in
            let pronunciation = try #require(sourced.record.pronunciations.first)
            return MergeUnit(
                source: sourced.source,
                profile: try #require(PipelineConstants.sourceProfiles[sourced.source]),
                spelling: sourced.record.spelling,
                detail: sourced.record.detail,
                pronunciation: pronunciation,
                identity: .american(try AmericanIPA(pronunciation.ipa))
            )
        }
        let record = try #require(records.first).record
        let entryID = EntryID(
            mergeKey: SpellingKeys.mergeKey(record.spelling),
            kind: record.kind,
            context: record.context
        )
        return try EntryDraft(entryID: entryID, units: units, names: names)
    }

    /// The pronunciations of records as the merge holds them.
    ///
    /// - Parameter records: The records.
    /// - Returns: The pronunciations, in order.
    /// - Throws: An error when a record has no profile or an invalid pronunciation.
    internal static func units(_ records: [SourcedRecord]) throws -> [MergeUnit] {
        try records.flatMap { sourced in
            let profile = try #require(PipelineConstants.sourceProfiles[sourced.source])
            return try sourced.record.pronunciations.enumerated().map { position, pronunciation in
                MergeUnit(
                    source: sourced.source,
                    profile: profile,
                    spelling: sourced.record.spelling,
                    detail: sourced.record.detail,
                    pronunciation: pronunciation,
                    identity: try PronunciationIdentity.of(pronunciation, source: sourced.source),
                    position: position
                )
            }
        }
    }

    /// Gives every pronunciation of a record a label.
    ///
    /// - Parameters:
    ///   - sourced: The record, with untagged pronunciations.
    ///   - label: The label.
    /// - Returns: The record with the label.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func labeled(
        _ sourced: SourcedRecord, _ label: PronunciationLabel
    ) throws -> SourcedRecord {
        let old = sourced.record
        let record = try Record(
            spelling: old.spelling,
            kind: old.kind,
            pronunciations: old.pronunciations.map { pronunciation in
                RecordPronunciation(ipa: pronunciation.ipa, label: label)
            },
            context: old.context,
            detail: old.detail,
            isFromOverrideList: sourced.source == .override
        )
        return SourcedRecord(source: sourced.source, record: record)
    }

    /// Makes a `word` record of tagged pronunciations.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - ipa: The pronunciations, each with its tags.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func tagged(
        _ source: String, _ spelling: String, _ ipa: [(String, [PronunciationTag])]
    ) throws -> SourcedRecord {
        let pronunciations = ipa.map { RecordPronunciation(ipa: $0.0, tags: $0.1) }
        return make(
            source, try Record(spelling: spelling, kind: .word, pronunciations: pronunciations))
    }

    /// Merges records with the fixture's name lists and no word ranks.
    ///
    /// - Parameter records: The records.
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the merge fails.
    internal static func merge(_ records: [SourcedRecord]) throws(PipelineError) -> MergeResult {
        try merge(records, wordRanks: [:])
    }

    /// Merges records with the fixture's name lists.
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - wordRanks: Word frequency ranks by search key.
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the merge fails.
    internal static func merge(
        _ records: [SourcedRecord], wordRanks: [String: Int]
    ) throws(PipelineError) -> MergeResult {
        try Merger(names: names, wordRanks: wordRanks).merge(records)
    }

    /// Makes a record with American pronunciations and one in its original language.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - kind: The kind, `word` or `name`.
    ///   - ipa: The American pronunciations; none for a record with only the original.
    ///   - original: The original language's code and the text in it.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule, or an error for a code that is
    ///   not a language's.
    internal static func borrowed(
        _ source: String,
        _ spelling: String,
        _ kind: EntryKind,
        _ ipa: [String],
        original: (language: String, ipa: String)
    ) throws -> SourcedRecord {
        guard let language = LanguageTag(original.language) else {
            throw PipelineError.missingInput(original.language)
        }
        let pronunciations =
            ipa.map { RecordPronunciation(ipa: $0) }
            + [RecordPronunciation(ipa: original.ipa, language: language, label: .original)]
        return make(
            source, try Record(spelling: spelling, kind: kind, pronunciations: pronunciations))
    }

    /// Merges records with the fixture's name lists and a drop list (REQ-MRG-10).
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - rows: The drop list's rows: each one's spelling, kind, context, language, IPA, and
    ///     source; the reason, the link, and the date are filled in.
    /// - Returns: The result.
    /// - Throws: `PipelineError` when a row is not valid or the merge fails.
    internal static func merge(
        _ records: [SourcedRecord], dropping rows: [[String]]
    ) throws(PipelineError) -> MergeResult {
        let text = BuildFixture.dropList(
            rows.map { $0 + ["wrong in its source", "https://example.org/page#L1", "2026-12-16"] })
        var merger = Merger(names: names, wordRanks: [:])
        merger.drops = try DropList.read(text, file: PipelineConstants.dropListPath)
        return try merger.merge(records)
    }

    /// The entry of a kind with a spelling.
    ///
    /// - Parameters:
    ///   - result: The merge's result.
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    /// - Returns: The entry, or nil.
    internal static func entry(
        _ result: MergeResult, _ spelling: String, _ kind: EntryKind
    ) -> Entry? {
        result.entries.first { $0.entry.spelling == spelling && $0.entry.kind == kind }?.entry
    }
}
