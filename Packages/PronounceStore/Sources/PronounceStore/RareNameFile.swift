import Foundation
import GRDB

/// Rows of `rare_name` in a file of their own, where the pipeline gathers millions of names in
/// batches before the dictionary is written, since they would not fit in memory (REQ-DB-11, D-494).
///
/// Several threads may add to it. The writer copies the rows into the dictionary by key, so their
/// order here does not matter (REQ-DB-7).
public struct RareNameFile: Sendable {
    /// What the rows hold as a whole.
    internal struct Totals {
        /// How many names there are.
        internal let names: Int

        /// How many pronunciations they have, the native forms' too.
        internal let pronunciations: Int
    }

    /// The name under which the writer reads the file.
    private static let schema = "gathered"

    /// Where the file is.
    public let url: URL

    /// Its connection.
    private let queue: DatabaseQueue

    /// Makes an empty file.
    ///
    /// - Parameter url: Where to make it; no file may be there.
    /// - Throws: `DictionaryWriteError.fileExists`, or `.database` for a failure of SQLite.
    public init(creating url: URL) throws(DictionaryWriteError) {
        guard !FileManager.default.fileExists(atPath: url.path) else {
            throw .fileExists(url.path)
        }
        self.url = url
        do {
            queue = try DatabaseQueue(path: url.path)
            try queue.write { try $0.execute(sql: DictionarySchema.rareNameTable) }
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// The names of some entries that a row holds whole, by their key (REQ-DB-11).
    ///
    /// - Parameters:
    ///   - entries: The entries; every other entry of one of their keys is among them.
    ///   - searchKeys: The `search_key` rows of their keys, each key once.
    /// - Returns: The rows.
    internal static func rows(of entries: [IndexedEntry], searchKeys: [SearchKeyRow])
        -> [StoredKey: RareName]
    {
        var entriesPerKey: [StoredKey: Int] = [:]
        for key in entries.flatMap(\.keys) {
            entriesPerKey[StoredKey(key), default: 0] += 1
        }
        let keyRows = Dictionary(
            uniqueKeysWithValues: searchKeys.map { (StoredKey($0.key), $0) })
        var found: [StoredKey: RareName] = [:]
        for item in entries where item.keys.count == 1 {
            let key = StoredKey(item.keys[0])
            if entriesPerKey[key] == 1, let row = keyRows[key], let name = RareName(item, row: row)
            {
                found[key] = name
            }
        }
        return found
    }

    /// Copies the rows of a file into a dictionary under way, in key order.
    ///
    /// - Parameter database: The dictionary's connection, inside the writer's one transaction, with
    ///   the file attached.
    /// - Returns: What was copied.
    /// - Throws: `DictionaryWriteError.searchKeysDoNotMatch` for a key that an entry has too, or
    ///   an error of SQLite.
    internal static func copy(into database: Database) throws -> Totals {
        let shared = try String.fetchOne(
            database,
            sql: """
                SELECT key FROM \(schema).rare_name
                WHERE key IN (SELECT key FROM main.search_key)
                    OR key IN (SELECT key FROM main.rare_name) LIMIT 1
                """)
        if let shared {
            throw DictionaryWriteError.searchKeysDoNotMatch(shared)
        }
        try database.execute(
            sql: """
                INSERT INTO main.rare_name (\(RareName.columns))
                SELECT \(RareName.columns) FROM \(schema).rare_name ORDER BY key
                """)
        let row = try Row.fetchOne(
            database,
            sql: """
                SELECT COUNT(*) AS names, COUNT(*) + COUNT(lang)
                    + COALESCE(SUM(length(ipa) - length(replace(ipa, '|', ''))), 0) AS prons
                FROM \(schema).rare_name
                """)
        return Totals(names: row?["names"] ?? 0, pronunciations: row?["prons"] ?? 0)
    }

    /// Lets a dictionary's connection read a file, for `copy(into:)`.
    ///
    /// - Parameters:
    ///   - url: The file.
    ///   - database: The connection, outside a transaction.
    /// - Throws: An error of SQLite.
    internal static func attach(_ url: URL, to database: Database) throws {
        try database.execute(sql: "ATTACH DATABASE ? AS \(schema)", arguments: [url.path])
    }

    /// Ends what `attach(_:to:)` began.
    ///
    /// - Parameter database: The connection, outside a transaction.
    /// - Throws: An error of SQLite.
    internal static func detach(from database: Database) throws {
        try database.execute(sql: "DETACH DATABASE \(schema)")
    }

    /// Adds names, when a row holds each of them whole.
    ///
    /// - Parameters:
    ///   - entries: The entries; no other entry of the dictionary has one of their keys.
    ///   - searchKeys: The `search_key` rows of their keys, each key once.
    /// - Returns: The entries that no row holds, which stand among the dictionary's entries. If
    ///   there is one, nothing was added.
    /// - Throws: `DictionaryWriteError.database` for a failure of SQLite, a key added before among
    ///   them.
    public func add(_ entries: [IndexedEntry], searchKeys: [SearchKeyRow])
        throws(DictionaryWriteError) -> [IndexedEntry]
    {
        let rows = Self.rows(of: entries, searchKeys: searchKeys)
        let others = entries.filter { item in
            item.keys.first.map { rows[StoredKey($0)] == nil } ?? true
        }
        guard others.isEmpty else {
            return others
        }
        do {
            try queue.write { database in
                for name in rows.sorted(by: { $0.key < $1.key }) {
                    try name.value.insert(into: database)
                }
            }
        } catch {
            throw .database(String(describing: error))
        }
        return []
    }

    /// Closes the file, before the dictionary's writer reads it.
    ///
    /// - Throws: `DictionaryWriteError.database` for a failure of SQLite.
    public func close() throws(DictionaryWriteError) {
        do {
            try queue.close()
        } catch {
            throw .database(String(describing: error))
        }
    }
}
