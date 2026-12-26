import Foundation
import GRDB
import PronounceKit

/// The dictionary file, opened read-only, and the only reads the app and the pipeline make of it
/// (`04` §4, REQ-DB-1, REQ-SEC-3).
///
/// Opening is synchronous: it reads `meta` at once (REQ-READ-5), so a caller opens the file off
/// the main actor (REQ-ARCH-5, R1-13). Each read after that is asynchronous and runs off the main
/// actor. None writes.
public final class DictionaryReader: Sendable {
    /// The value SQLite reads as "no limit".
    private static let noLimit = -1

    /// The values of `meta`, read when the file was opened (REQ-READ-5, D-93).
    public let facts: DictionaryFacts

    /// The read-only connection.
    internal let queue: DatabaseQueue

    /// Opens a dictionary file read-only and reads its `meta` once (REQ-READ-5).
    ///
    /// It reads the file before it returns, so call it off the main actor (REQ-ARCH-5, R1-13).
    ///
    /// - Parameter url: The file.
    /// - Throws: `DictionaryReadError.missing` when there is no file,
    ///   `DictionaryReadError.notADictionary` when it is not a database or has no valid `meta`
    ///   (a value of the wrong type included, R1-9), and
    ///   `DictionaryReadError.unsupportedSchemaVersion` for another schema version (REQ-DB-3).
    public init(url: URL) throws(DictionaryReadError) {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw .missing(url.path)
        }
        var configuration = Configuration()
        configuration.readonly = true
        let meta: [String: String]
        do {
            queue = try DatabaseQueue(path: url.path, configuration: configuration)
            meta = try queue.read { database in
                var values: [String: String] = [:]
                for row in try Row.fetchAll(database, sql: "SELECT key, value FROM meta") {
                    let key: String = try row.value("key", in: "meta")
                    let value: String = try row.value("value", in: "meta")
                    values[key] = value
                }
                return values
            }
        } catch {
            throw .notADictionary(String(describing: error))
        }
        facts = try DictionaryFacts(meta: meta)
    }

    /// The entries for a search key, in `sort` order, each with its pronunciations in `position`
    /// order and their sources and references (REQ-READ-1, REQ-DB-4).
    ///
    /// - Parameter key: A search key (REQ-KEY-1); an empty one matches nothing (REQ-KEY-2).
    /// - Returns: The entries.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses or a value of
    ///   the wrong type, `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func entries(forKey key: String) async throws(DictionaryReadError) -> [Entry] {
        guard !key.isEmpty else {
            return []
        }
        return try await read { database in
            let entries = try EntryLoader.entries(
                database,
                sql: """
                    SELECT \(EntryLoader.entryColumns) FROM entry_key
                    JOIN entry ON entry.id = entry_key.entry_id
                    WHERE entry_key.key = ? ORDER BY entry.sort
                    """,
                arguments: [key])
            // REQ-DB-11: a rare name is the only entry of its key.
            return entries.isEmpty
                ? try RareName.rows(database, "WHERE key = ?", arguments: [key]).map { rare in
                    try rare.entry()
                } : entries
        }
    }

    /// The entries whose spelling and context together hold every word of a query as a prefix,
    /// in `sort` order (REQ-READ-3, D-90, D-91).
    ///
    /// - Parameters:
    ///   - query: What the user typed; it is split into tokens (REQ-KEY-5).
    ///   - limit: The most entries to return, or nil for all.
    /// - Returns: The entries; none when the query has no token.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses or a value of
    ///   the wrong type, `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func fullTextMatches(for query: String, limit: Int? = nil)
        async throws(DictionaryReadError) -> [Entry]
    {
        guard let expression = FullText.expression(for: query) else {
            return []
        }
        let count = limit ?? Self.noLimit
        return try await read { database in
            try EntryLoader.entries(
                database,
                sql: """
                    SELECT \(EntryLoader.entryColumns) FROM entry_fts
                    JOIN entry ON entry.id = entry_fts.rowid
                    WHERE entry_fts MATCH ? ORDER BY entry.sort LIMIT ?
                    """,
                arguments: [expression, count])
        }
    }

    /// The entries with a pronunciation that at least so many sources give, in `sort` order,
    /// for the pipeline's canaries (REQ-GEN-2, D-319); the app never asks for them.
    ///
    /// - Parameter minimum: The fewest sources, each counted once whatever its references.
    /// - Returns: The entries, each whole.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses or a value of
    ///   the wrong type, `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func entries(withPronunciationSources minimum: Int)
        async throws(DictionaryReadError) -> [Entry]
    {
        try await read { database in
            try EntryLoader.entries(
                database,
                sql: """
                    SELECT \(EntryLoader.entryColumns) FROM entry WHERE entry.id IN (
                        SELECT pron.entry_id FROM pron JOIN pron_source
                        ON pron_source.pron_id = pron.id GROUP BY pron.id
                        HAVING COUNT(DISTINCT pron_source.source_id) >= ?)
                    ORDER BY entry.sort
                    """,
                arguments: [minimum])
        }
    }

    /// The entries that say more than their spelling: those with a detail, but no name that a
    /// source describes, and the words split by their senses, in `sort` order, for the pipeline's
    /// check of the descriptions (REQ-REV-8, REQ-REV-13); the app never asks for them.
    ///
    /// - Returns: The entries, each whole.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses or a value of
    ///   the wrong type, `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func describedEntries() async throws(DictionaryReadError) -> [Entry] {
        try await read { database in
            try EntryLoader.entries(
                database,
                sql: """
                    SELECT \(EntryLoader.entryColumns) FROM entry
                    WHERE (detail IS NOT NULL AND (kind <> ? OR detail_ai)) OR sense IS NOT NULL
                    ORDER BY sort
                    """,
                arguments: [EntryKind.name.code])
        }
    }

    /// Every `source` row, in rank order, for the data sources screen (REQ-READ-4).
    ///
    /// - Returns: The sources.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func sources() async throws(DictionaryReadError) -> [DictionarySource] {
        try await read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT code, name, rank, license, url, version, credit FROM source
                    ORDER BY rank
                    """)
            return try rows.map { row throws(DictionaryReadError) in
                DictionarySource(
                    code: SourceCode(rawValue: try row.value("code", in: "source")),
                    name: try row.value("name", in: "source"),
                    rank: try row.value("rank", in: "source"),
                    license: try row.value("license", in: "source"),
                    url: try row.value("url", in: "source"),
                    version: try row.value("version", in: "source"),
                    credit: try row.value("credit", in: "source")
                )
            }
        }
    }

    /// Runs one read off the main actor and gives its errors the reader's type.
    ///
    /// A read whose task is cancelled is `cancelled`, never a failure of the file, so that a
    /// caller does not take a cancelled read for a damaged dictionary (REQ-DB-3, R1-10).
    ///
    /// - Parameter body: The read.
    /// - Returns: What the read returns.
    /// - Throws: `DictionaryReadError`: the read's own, `cancelled` when the task was cancelled,
    ///   or `database` for an error of SQLite.
    internal func read<Value: Sendable>(
        _ body: @escaping @Sendable (Database) throws -> Value
    ) async throws(DictionaryReadError) -> Value {
        do {
            return try await queue.read(body)
        } catch let error as DictionaryReadError {
            throw error
        } catch is CancellationError {
            throw .cancelled
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// Closes the connection when the last reference goes.
    deinit {
        // GRDB closes the connection itself.
    }
}
