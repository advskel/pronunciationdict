import GRDB
import PronounceKit

/// The reads of the search keys, a rare name's included (REQ-READ-2, REQ-READ-6 to REQ-READ-8).
extension DictionaryReader {
    /// The last code point of Unicode, which sorts after every other.
    private static let lastCodePoint = "\u{10FFFF}"

    /// The condition that a key starts with a query's first value; its second is the same text with
    /// the last code point after it.
    ///
    /// It is a range on the key, so that the table's own order finds the rows; the last code point
    /// of Unicode sorts after every other, and the third test keeps the range exact.
    private static let prefixCondition =
        "key >= ?1 AND key < ?2 AND substr(key, 1, length(?1)) = ?1"

    /// The search keys that an entry of a kind has, for the pipeline (REQ-GEN-1, D-470); the app
    /// never asks for them.
    ///
    /// - Parameter kind: The kind.
    /// - Returns: The keys.
    /// - Throws: `DictionaryReadError.cancelled` or `DictionaryReadError.database`.
    public func keys(ofKind kind: EntryKind) async throws(DictionaryReadError) -> Set<String> {
        try await read { database in
            let keys = try String.fetchSet(
                database,
                sql: """
                    SELECT entry_key.key FROM entry_key
                    JOIN entry ON entry.id = entry_key.entry_id WHERE entry.kind = ?
                    """,
                arguments: [kind.code])
            return kind == .name
                ? keys.union(try String.fetchSet(database, sql: "SELECT key FROM rare_name")) : keys
        }
    }

    /// The spellings of a kind's entries, for the pipeline (REQ-GEN-14, D-526); not those of the
    /// rare names, each a single word.
    ///
    /// - Parameter kind: The kind.
    /// - Returns: The spellings, one for each entry.
    /// - Throws: `DictionaryReadError.cancelled` or `DictionaryReadError.database`.
    public func spellings(ofKind kind: EntryKind) async throws(DictionaryReadError) -> [String] {
        try await read { database in
            try String.fetchAll(
                database, sql: "SELECT spelling FROM entry WHERE kind = ?", arguments: [kind.code])
        }
    }

    /// The spelling and the context of each entry of a kind, for the pipeline (REQ-GEN-14, D-534).
    ///
    /// - Parameter kind: The kind.
    /// - Returns: The pairs, one for each entry; an empty context for none.
    /// - Throws: `DictionaryReadError.cancelled` or `DictionaryReadError.database`.
    public func contexts(ofKind kind: EntryKind) async throws(DictionaryReadError)
        -> [(spelling: String, context: String)]
    {
        try await read { database in
            let rows = try Row.fetchAll(
                database,
                sql: "SELECT spelling, context FROM entry WHERE kind = ?",
                arguments: [kind.code]
            )
            return rows.map { (spelling: $0["spelling"], context: $0["context"] ?? "") }
        }
    }

    /// Every `search_key` row, in key order, those not listed too, for the pipeline (REQ-READ-2);
    /// the app reads the listed ones in pages.
    ///
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func searchKeys() async throws(DictionaryReadError) -> [SearchKeyRow] {
        let rows = try await searchKeyRows(
            sql: "SELECT key, popularity, display, listed FROM search_key ORDER BY key",
            arguments: [])
        let rare = try await rareRows("ORDER BY key", arguments: [])
        return (rows + rare).sorted { StoredKey($0.key) < StoredKey($1.key) }
    }

    /// How much the listed search keys take, so that the key list takes its memory once
    /// (REQ-READ-2, P-DEV-6).
    ///
    /// - Returns: The size.
    /// - Throws: `DictionaryReadError.cancelled` or `DictionaryReadError.database`.
    public func keyListSize() async throws(DictionaryReadError) -> KeyListSize {
        try await read { database in
            let row = try Row.fetchOne(
                database,
                sql: """
                    SELECT COUNT(*) AS keys, SUM(length(CAST(key AS BLOB))) AS key_bytes,
                        SUM(CASE WHEN display = key THEN 0
                            ELSE length(CAST(display AS BLOB)) END) AS display_bytes
                    FROM search_key WHERE listed
                    """)
            return KeyListSize(
                count: row?["keys"] ?? 0,
                keyBytes: row?["key_bytes"] ?? 0,
                displayBytes: row?["display_bytes"] ?? 0
            )
        }
    }

    /// One page of the `search_key` rows in key order, so that the key list loads in short
    /// reads that let other reads run between them (REQ-READ-2, REQ-SRCH-1).
    ///
    /// - Parameters:
    ///   - key: The last key of the page before, or nil for the first page.
    ///   - limit: The most rows in the page.
    /// - Returns: The rows after `key`, in key order; fewer than `limit` on the last page.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func searchKeys(after key: String?, limit: Int) async throws(DictionaryReadError)
        -> [SearchKeyRow]
    {
        try await searchKeyRows(
            sql: """
                SELECT key, popularity, display, listed FROM search_key
                WHERE key > ? AND listed ORDER BY key LIMIT ?
                """,
            arguments: [key ?? "", limit])
    }

    /// The `search_key` rows whose key starts with some text, most popular first, then
    /// shortest, then by code points: the suggestions until the key list is in memory
    /// (REQ-READ-6, REQ-SRCH-1, D-235).
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key (REQ-KEY-1); an empty one matches nothing
    ///     (REQ-KEY-2).
    ///   - limit: The most rows to return.
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func searchKeys(startingWith prefix: String, limit: Int)
        async throws(DictionaryReadError) -> [SearchKeyRow]
    {
        let rows = try await prefixRows(prefix, condition: "", limit: limit)
        guard rows.count < limit else {
            return rows
        }
        return rows + (try await rareKeys(startingWith: prefix, limit: limit - rows.count))
    }

    /// The same for the keys the key list in memory does not have, once it is loaded
    /// (REQ-READ-6, REQ-SRCH-2, D-404).
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key (REQ-KEY-1); an empty one matches nothing
    ///     (REQ-KEY-2).
    ///   - limit: The most rows to return.
    /// - Returns: The rows that are not listed.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func unlistedSearchKeys(startingWith prefix: String, limit: Int)
        async throws(DictionaryReadError) -> [SearchKeyRow]
    {
        try await prefixRows(prefix, condition: "AND NOT listed", limit: limit)
    }

    /// The keys of the rare names that start with some text, most popular first, then shortest,
    /// then by code points: suggestions only when too few others fit, since a first letter begins
    /// hundreds of thousands (REQ-READ-6, REQ-DB-11).
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key (REQ-KEY-1); an empty one matches nothing
    ///     (REQ-KEY-2).
    ///   - limit: The most rows to return.
    /// - Returns: The rows, none of them listed.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func rareKeys(startingWith prefix: String, limit: Int)
        async throws(DictionaryReadError) -> [SearchKeyRow]
    {
        guard !prefix.isEmpty else {
            return []
        }
        return try await rareRows(
            """
            WHERE \(Self.prefixCondition) ORDER BY popularity DESC, length(key), key LIMIT ?3
            """,
            arguments: [prefix, prefix + Self.lastCodePoint, limit])
    }

    /// Whether a key that the key list does not have, a rare name's included, starts with some
    /// text (REQ-READ-8, D-404).
    ///
    /// - Parameter prefix: The start of a search key; an empty one starts none.
    /// - Returns: True when one does.
    /// - Throws: `DictionaryReadError.cancelled` or `DictionaryReadError.database`.
    public func hasUnlistedKey(startingWith prefix: String) async throws(DictionaryReadError)
        -> Bool
    {
        guard !prefix.isEmpty else {
            return false
        }
        return try await read { database in
            try Bool.fetchOne(
                database,
                sql: """
                    SELECT EXISTS (
                        SELECT 1 FROM search_key WHERE \(Self.prefixCondition) AND NOT listed)
                    OR EXISTS (SELECT 1 FROM rare_name WHERE \(Self.prefixCondition))
                    """,
                arguments: [prefix, prefix + Self.lastCodePoint]) ?? false
        }
    }

    /// The popularity of one search key, listed or not (REQ-READ-7, D-497).
    ///
    /// - Parameter key: A search key (REQ-KEY-1).
    /// - Returns: Its popularity, or nil when the file has no such key.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    public func popularity(ofKey key: String) async throws(DictionaryReadError) -> Int? {
        try await read { database in
            try Int.fetchOne(
                database,
                sql: """
                    SELECT popularity FROM search_key WHERE key = ?1
                    UNION ALL SELECT popularity FROM rare_name WHERE key = ?1
                    """,
                arguments: [key])
        }
    }

    /// The rare names a query selects, as search-key rows that are not listed.
    ///
    /// - Parameters:
    ///   - condition: What follows `FROM rare_name`, fixed text of this file.
    ///   - arguments: Its bound values.
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError` when the file cannot be read.
    private func rareRows(_ condition: String, arguments: StatementArguments)
        async throws(DictionaryReadError) -> [SearchKeyRow]
    {
        try await read { database in
            try RareName.rows(database, condition, arguments: arguments).map { rare in
                SearchKeyRow(
                    key: rare.key,
                    popularity: rare.popularity,
                    display: rare.display,
                    isListed: false
                )
            }
        }
    }

    /// The `search_key` rows whose key starts with some text and that meet a condition, in
    /// REQ-READ-6's order.
    ///
    /// - Parameters:
    ///   - prefix: The start of a search key.
    ///   - condition: More of the query's `WHERE`, fixed text of this file, or nothing.
    ///   - limit: The most rows to return.
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError` when the file cannot be read.
    private func prefixRows(_ prefix: String, condition: String, limit: Int)
        async throws(DictionaryReadError) -> [SearchKeyRow]
    {
        guard !prefix.isEmpty else {
            return []
        }
        return try await searchKeyRows(
            sql: """
                SELECT key, popularity, display, listed FROM search_key
                WHERE \(Self.prefixCondition) \(condition)
                ORDER BY popularity DESC, length(key), key LIMIT ?3
                """,
            arguments: [prefix, prefix + Self.lastCodePoint, limit])
    }

    /// Reads `search_key` rows.
    ///
    /// - Parameters:
    ///   - sql: The query, which selects `key`, `popularity`, `display`, and `listed`.
    ///   - arguments: Its values, bound and never spliced in (REQ-SEC-4).
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type,
    ///   `DictionaryReadError.cancelled`, or `DictionaryReadError.database`.
    private func searchKeyRows(sql: String, arguments: StatementArguments)
        async throws(DictionaryReadError) -> [SearchKeyRow]
    {
        try await read { database in
            let rows = try Row.fetchAll(database, sql: sql, arguments: arguments)
            return try rows.map { row throws(DictionaryReadError) in
                SearchKeyRow(
                    key: try row.value("key", in: "search_key"),
                    popularity: try row.value("popularity", in: "search_key"),
                    display: try row.value("display", in: "search_key"),
                    isListed: try row.value("listed", in: "search_key")
                )
            }
        }
    }
}
