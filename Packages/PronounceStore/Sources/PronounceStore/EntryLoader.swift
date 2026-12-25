import GRDB
import PronounceKit

/// Builds entries from the dictionary's rows, through the entry model's own checks, so that a
/// damaged row is an error and never shown (REQ-READ-1, REQ-READ-3).
///
/// Every value is decoded through a throwing accessor, so a value of the wrong type is an error
/// too (R1-9).
internal enum EntryLoader {
    /// The columns of `entry` that a query handed to `entries` must select.
    internal static let entryColumns =
        "entry.id, entry.spelling, entry.kind, entry.context, entry.detail, "
        + "entry.detail_ai, entry.sense"

    /// Reads the entries a query selects, in its order.
    ///
    /// - Parameters:
    ///   - database: The connection.
    ///   - sql: A query that selects `entryColumns`.
    ///   - arguments: Its bound values (REQ-SEC-4).
    /// - Returns: The entries, each with its pronunciations in `position` order.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses, or an error of
    ///   SQLite.
    internal static func entries(
        _ database: Database,
        sql: String,
        arguments: StatementArguments
    ) throws -> [Entry] {
        try Row.fetchAll(database, sql: sql, arguments: arguments).map { row in
            try entry(database, row: row)
        }
    }

    /// Builds one entry from its row.
    ///
    /// - Parameters:
    ///   - database: The connection.
    ///   - row: The entry's row.
    /// - Returns: The entry.
    /// - Throws: `DictionaryReadError.damaged` or an error of SQLite.
    internal static func entry(_ database: Database, row: Row) throws -> Entry {
        let rowID: Int = try row.value("id", in: "entry")
        let kindCode: String = try row.value("kind", in: "entry")
        guard let kind = EntryKind(code: kindCode) else {
            throw DictionaryReadError.damaged("entry \(rowID): unknown kind \(kindCode)")
        }
        let pronRows = try Row.fetchAll(
            database,
            sql: """
                SELECT id, ipa, lang, label, note, confidence, reviewed, written, traditional
                FROM pron
                WHERE entry_id = ? ORDER BY position
                """,
            arguments: [rowID])
        let pronunciations = try pronRows.map { pronRow in
            try pronunciation(database, row: pronRow)
        }
        let spelling: String = try row.value("spelling", in: "entry")
        let context: String = try row.value("context", in: "entry")
        let detail: String? = try row.value("detail", in: "entry")
        let isDetailFromAI: Bool = try row.value("detail_ai", in: "entry")
        let senseText: String? = try row.value("sense", in: "entry")
        do {
            return try Entry(
                spelling: spelling,
                kind: kind,
                pronunciations: pronunciations,
                context: context,
                detail: detail,
                isDetailFromAI: isDetailFromAI,
                sense: PronunciationTag.tags(from: senseText)
            )
        } catch {
            throw DictionaryReadError.damaged("entry \(rowID): \(error)")
        }
    }

    /// Builds one pronunciation, with its sources in rank order and their references
    /// (REQ-READ-1, REQ-DB-10).
    ///
    /// - Parameters:
    ///   - database: The connection.
    ///   - row: The pronunciation's row.
    /// - Returns: The pronunciation.
    /// - Throws: `DictionaryReadError.damaged` or an error of SQLite.
    private static func pronunciation(_ database: Database, row: Row) throws -> Pronunciation {
        let rowID: Int = try row.value("id", in: "pron")
        let languageCode: String = try row.value("lang", in: "pron")
        let labelCode: String = try row.value("label", in: "pron")
        guard let language = LanguageTag(languageCode),
            let label = PronunciationLabel(code: labelCode)
        else {
            throw DictionaryReadError.damaged("pron \(rowID): unknown lang or label")
        }
        var sources: [SourceCode] = []
        var references: [SourceReference] = []
        let sourceRows = try Row.fetchAll(
            database,
            sql: """
                SELECT source.code, pron_source.ref FROM pron_source
                JOIN source ON source.id = pron_source.source_id
                WHERE pron_source.pron_id = ? ORDER BY source.rank, pron_source.ref
                """,
            arguments: [rowID])
        for sourceRow in sourceRows {
            let source = SourceCode(rawValue: try sourceRow.value("code", in: "source"))
            if sources.last != source {
                sources.append(source)
            }
            let reference: String = try sourceRow.value("ref", in: "pron_source")
            if !reference.isEmpty {
                references.append(SourceReference(source: source, text: reference))
            }
        }
        let ipa: String = try row.value("ipa", in: "pron")
        let confidence: Double = try row.value("confidence", in: "pron")
        let note: String? = try row.value("note", in: "pron")
        let reviewed: Bool = try row.value("reviewed", in: "pron")
        let written: String? = try row.value("written", in: "pron")
        let traditional: String? = try row.value("traditional", in: "pron")
        do {
            return try Pronunciation(
                ipa: ipa,
                language: language,
                label: label,
                sources: sources,
                confidence: confidence,
                note: note,
                reviewed: reviewed,
                references: references,
                written: written.map { NativeSpelling($0, traditional: traditional) }
            )
        } catch {
            throw DictionaryReadError.damaged("pron \(rowID): \(error)")
        }
    }
}
