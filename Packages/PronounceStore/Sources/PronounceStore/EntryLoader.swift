import GRDB
import PronounceKit

/// Builds entries from the dictionary's rows, through the entry model's own checks, so that a
/// damaged row is an error and never shown (REQ-READ-1, REQ-READ-3).
internal enum EntryLoader {
    /// The columns of `entry` that a query handed to `entries` must select.
    internal static let entryColumns =
        "entry.id, entry.spelling, entry.kind, entry.context, entry.detail"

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
        let rowID: Int = row["id"]
        let kindCode: String = row["kind"]
        guard let kind = EntryKind(code: kindCode) else {
            throw DictionaryReadError.damaged("entry \(rowID): unknown kind \(kindCode)")
        }
        let pronRows = try Row.fetchAll(
            database,
            sql: """
                SELECT id, ipa, lang, label, note, confidence, reviewed FROM pron
                WHERE entry_id = ? ORDER BY position
                """,
            arguments: [rowID])
        let pronunciations = try pronRows.map { pronRow in
            try pronunciation(database, row: pronRow)
        }
        do {
            return try Entry(
                spelling: row["spelling"],
                kind: kind,
                pronunciations: pronunciations,
                context: row["context"],
                detail: row["detail"]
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
        let rowID: Int = row["id"]
        let languageCode: String = row["lang"]
        let labelCode: String = row["label"]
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
            let source = SourceCode(rawValue: sourceRow["code"])
            if sources.last != source {
                sources.append(source)
            }
            let reference: String = sourceRow["ref"]
            if !reference.isEmpty {
                references.append(SourceReference(source: source, text: reference))
            }
        }
        do {
            return try Pronunciation(
                ipa: row["ipa"],
                language: language,
                label: label,
                sources: sources,
                confidence: row["confidence"],
                note: row["note"],
                reviewed: row["reviewed"],
                references: references
            )
        } catch {
            throw DictionaryReadError.damaged("pron \(rowID): \(error)")
        }
    }
}
