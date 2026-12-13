import Foundation
import GRDB
import PronounceKit

/// The dictionary file, opened read-only, and the only reads the app and the pipeline make of it
/// (`04` §4, REQ-DB-1, REQ-SEC-3).
///
/// Each read is asynchronous, so it runs off the main actor (REQ-ARCH-5). None writes.
public final class DictionaryReader: Sendable {
    /// The value SQLite reads as "no limit".
    private static let noLimit = -1

    /// The values of `meta`, read when the file was opened (REQ-READ-5, D-93).
    public let facts: DictionaryFacts

    /// The read-only connection.
    internal let queue: DatabaseQueue

    /// Opens a dictionary file read-only and reads its `meta` once (REQ-READ-5).
    ///
    /// - Parameter url: The file.
    /// - Throws: `DictionaryReadError.missing` when there is no file,
    ///   `DictionaryReadError.notADictionary` when it is not a database or has no valid `meta`,
    ///   and `DictionaryReadError.unsupportedSchemaVersion` for another schema version
    ///   (REQ-DB-3).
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
                    values[row["key"]] = row["value"]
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
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses, or
    ///   `DictionaryReadError.database`.
    public func entries(forKey key: String) async throws(DictionaryReadError) -> [Entry] {
        guard !key.isEmpty else {
            return []
        }
        return try await read { database in
            try EntryLoader.entries(
                database,
                sql: """
                    SELECT \(EntryLoader.entryColumns) FROM entry_key
                    JOIN entry ON entry.id = entry_key.entry_id
                    WHERE entry_key.key = ? ORDER BY entry.sort
                    """,
                arguments: [key])
        }
    }

    /// Every `search_key` row, in key order, for the in-memory key list (REQ-READ-2).
    ///
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError.database`.
    public func searchKeys() async throws(DictionaryReadError) -> [SearchKeyRow] {
        try await read { database in
            let rows = try Row.fetchAll(
                database, sql: "SELECT key, popularity, display FROM search_key ORDER BY key")
            return rows.map { row in
                SearchKeyRow(
                    key: row["key"], popularity: row["popularity"], display: row["display"])
            }
        }
    }

    /// The entries whose spelling and context together hold every word of a query as a prefix,
    /// in `sort` order (REQ-READ-3, D-90, D-91).
    ///
    /// - Parameters:
    ///   - query: What the user typed; it is split into tokens (REQ-KEY-5).
    ///   - limit: The most entries to return, or nil for all.
    /// - Returns: The entries; none when the query has no token.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses, or
    ///   `DictionaryReadError.database`.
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

    /// Every `source` row, in rank order, for the data sources screen (REQ-READ-4).
    ///
    /// - Returns: The sources.
    /// - Throws: `DictionaryReadError.database`.
    public func sources() async throws(DictionaryReadError) -> [DictionarySource] {
        try await read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT code, name, rank, license, url, version, credit FROM source
                    ORDER BY rank
                    """)
            return rows.map { row in
                DictionarySource(
                    code: SourceCode(rawValue: row["code"]),
                    name: row["name"],
                    rank: row["rank"],
                    license: row["license"],
                    url: row["url"],
                    version: row["version"],
                    credit: row["credit"]
                )
            }
        }
    }

    /// Runs one read off the main actor and gives its errors the reader's type.
    ///
    /// - Parameter body: The read.
    /// - Returns: What the read returns.
    /// - Throws: `DictionaryReadError`: the read's own, or `database` for an error of SQLite.
    private func read<Value: Sendable>(
        _ body: @escaping @Sendable (Database) throws -> Value
    ) async throws(DictionaryReadError) -> Value {
        do {
            return try await queue.read(body)
        } catch let error as DictionaryReadError {
            throw error
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// Closes the connection when the last reference goes.
    deinit {
        // GRDB closes the connection itself.
    }
}
