import Foundation
import GRDB
import PronounceKit

/// Writes a dictionary file the same way every time (REQ-DB-4 to REQ-DB-7, D-94).
public enum DictionaryWriter {
    /// Writes a new dictionary file.
    ///
    /// Rows go in an order that does not depend on the input's: sources by rank, entries by
    /// `sort`, pronunciations by position, keys by their UTF-8 bytes, as SQLite compares them
    /// (R1-11). Two sources of one rank are refused. The file holds no timestamp, stays in
    /// rollback-journal mode so that it opens read-only from the app bundle, and is vacuumed last
    /// (REQ-DB-7). Every value is bound (REQ-SEC-4).
    ///
    /// - Parameters:
    ///   - contents: What the dictionary holds.
    ///   - url: Where to write it; no file may be there.
    /// - Throws: `DictionaryWriteError` for input that cannot be written consistently, a file
    ///   already at the path, or a failure of SQLite.
    public static func write(_ contents: DictionaryContents, to url: URL)
        throws(DictionaryWriteError)
    {
        let sourceIDs = try check(contents)
        guard !FileManager.default.fileExists(atPath: url.path) else {
            throw .fileExists(url.path)
        }
        do {
            let queue = try DatabaseQueue(path: url.path)
            if let names = contents.rareNames {
                try queue.writeWithoutTransaction { try RareNameFile.attach(names, to: $0) }
            }
            // REQ-DB-7: one transaction, since the file counts them.
            try queue.write { database in
                for statement in DictionarySchema.statements {
                    try database.execute(sql: statement)
                }
                try insert(contents, sourceIDs: sourceIDs, into: database)
            }
            try queue.writeWithoutTransaction { database in
                if contents.rareNames != nil {
                    try RareNameFile.detach(from: database)
                }
                try database.execute(sql: "INSERT INTO entry_fts(entry_fts) VALUES('optimize')")
                try database.execute(sql: "VACUUM")
            }
            try queue.close()
        } catch let error as DictionaryWriteError {
            throw error
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// Checks the input and numbers the sources by rank.
    ///
    /// Two sources of one rank are refused, so that their order never depends on the input's
    /// (REQ-DB-7, P-SRC, R1-11).
    ///
    /// - Parameter contents: What the dictionary is to hold.
    /// - Returns: Each source's row id, 1 for the highest rank.
    /// - Throws: `DictionaryWriteError` for the first rule the input breaks.
    private static func check(_ contents: DictionaryContents) throws(DictionaryWriteError)
        -> [SourceCode: Int]
    {
        guard !contents.dataVersion.isEmpty else {
            throw .emptyDataVersion
        }
        var sourceIDs: [SourceCode: Int] = [:]
        var ranks: Set<Int> = []
        for (index, source) in contents.sources.sorted(by: { $0.rank < $1.rank }).enumerated() {
            guard sourceIDs.updateValue(index + 1, forKey: source.code) == nil else {
                throw .duplicateSource(source.code)
            }
            guard ranks.insert(source.rank).inserted else {
                throw .duplicateRank(source.rank)
            }
        }
        let keys = try checkEntries(contents.entries, sourceIDs: sourceIDs)
        try checkSearchKeys(contents.searchKeys, keys: keys)
        return sourceIDs
    }

    /// Checks the entries: a different `sort` each, at least one key each, and only known
    /// sources (REQ-DB-4).
    ///
    /// - Parameters:
    ///   - entries: The entries.
    ///   - sourceIDs: Each known source's row id.
    /// - Returns: Every key of every entry, as SQLite compares them (R1-11).
    /// - Throws: `DictionaryWriteError` for the first rule an entry breaks.
    private static func checkEntries(_ entries: [IndexedEntry], sourceIDs: [SourceCode: Int])
        throws(DictionaryWriteError) -> Set<StoredKey>
    {
        var sorts: Set<Int> = []
        var keys: Set<StoredKey> = []
        for item in entries {
            guard sorts.insert(item.sort).inserted else {
                throw .sortGivenTwice(item.sort)
            }
            guard !item.keys.isEmpty, !item.keys.contains("") else {
                throw .missingKey(item.entry.spelling)
            }
            keys.formUnion(item.keys.map(StoredKey.init))
            let sources = item.entry.pronunciations.flatMap(\.sources)
            if let unknown = sources.first(where: { sourceIDs[$0] == nil }) {
                throw .unknownSource(unknown)
            }
        }
        return keys
    }

    /// Checks that the `search_key` rows are exactly the entries' keys, once each, with a
    /// popularity of P-SRCH-7 (REQ-DB-5).
    ///
    /// Keys compare by their bytes, as SQLite compares them, and not as Swift compares text,
    /// which takes composed and decomposed letters for the same (R1-11).
    ///
    /// - Parameters:
    ///   - rows: The `search_key` rows.
    ///   - keys: Every key of every entry.
    /// - Throws: `DictionaryWriteError` for the first rule the rows break.
    private static func checkSearchKeys(_ rows: [SearchKeyRow], keys: Set<StoredKey>)
        throws(DictionaryWriteError)
    {
        var seen: Set<StoredKey> = []
        for row in rows {
            let key = StoredKey(row.key)
            guard keys.contains(key), seen.insert(key).inserted else {
                throw .searchKeysDoNotMatch(row.key)
            }
            guard StoreConstants.popularity.contains(row.popularity) else {
                throw .popularityOutOfRange(row.key)
            }
        }
        if let missing = keys.subtracting(seen).min() {
            throw .searchKeysDoNotMatch(missing.text)
        }
    }

    /// Inserts every row, in the fixed order of REQ-DB-7.
    ///
    /// - Parameters:
    ///   - contents: What the dictionary holds, already checked.
    ///   - sourceIDs: Each source's row id.
    ///   - database: The new file's connection.
    /// - Throws: An error of SQLite.
    private static func insert(
        _ contents: DictionaryContents,
        sourceIDs: [SourceCode: Int],
        into database: Database
    ) throws {
        for source in contents.sources.sorted(by: { $0.rank < $1.rank }) {
            try database.execute(
                sql: """
                    INSERT INTO source (id, code, name, rank, license, url, version, credit)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    sourceIDs[source.code],
                    source.code.rawValue,
                    source.name,
                    source.rank,
                    source.license,
                    source.url,
                    source.version,
                    source.credit,
                ]
            )
        }
        let rare = RareNameFile.rows(of: contents.entries, searchKeys: contents.searchKeys)
        var pronCount = 0
        let common = contents.entries.filter { rare[StoredKey($0.keys[0])] == nil }
        for (index, item) in common.sorted(by: { $0.sort < $1.sort }).enumerated() {
            let entryID = index + 1
            try insert(item, rowID: entryID, into: database)
            pronCount = try insertPronunciations(
                of: item.entry,
                entryID: entryID,
                after: pronCount,
                sourceIDs: sourceIDs,
                into: database
            )
        }
        for row in contents.searchKeys.sorted(by: { StoredKey($0.key) < StoredKey($1.key) }) {
            if let name = rare[StoredKey(row.key)] {
                try name.insert(into: database)
                continue
            }
            try database.execute(
                sql: """
                    INSERT INTO search_key (key, popularity, display, listed) VALUES (?, ?, ?, ?)
                    """,
                arguments: [row.key, row.popularity, row.display, row.isListed])
        }
        let gathered = try contents.rareNames.map { _ in try RareNameFile.copy(into: database) }
        try insertFacts(of: contents, gathered: gathered, into: database)
    }

    /// Inserts the `meta` rows (REQ-DB-2); the counts are of every entry, the rare names' too.
    ///
    /// - Parameters:
    ///   - contents: What the dictionary holds.
    ///   - gathered: What the file of rare names held, if there is one.
    ///   - database: The new file's connection.
    /// - Throws: An error of SQLite.
    private static func insertFacts(
        of contents: DictionaryContents, gathered: RareNameFile.Totals?, into database: Database
    ) throws {
        let prons = contents.entries.reduce(0) { $0 + $1.entry.pronunciations.count }
        let meta = [
            StoreConstants.schemaVersionKey: String(StoreConstants.schemaVersion),
            StoreConstants.dataVersionKey: contents.dataVersion,
            StoreConstants.licenseKey: StoreConstants.license,
            StoreConstants.entryCountKey: String(
                contents.entries.count + (gathered?.names ?? 0)),
            StoreConstants.pronCountKey: String(prons + (gathered?.pronunciations ?? 0)),
        ]
        for (key, value) in meta.sorted(by: { $0.key < $1.key }) {
            try database.execute(
                sql: "INSERT INTO meta (key, value) VALUES (?, ?)", arguments: [key, value])
        }
    }

    /// Inserts one entry, its keys, and its full-text row (REQ-DB-4, REQ-DB-6).
    ///
    /// Its `sort` is its row id, its place among the entries, so that no rare name, wherever it
    /// was gathered, changes it (REQ-DB-7).
    ///
    /// - Parameters:
    ///   - item: The entry with its keys.
    ///   - rowID: The entry's row id.
    ///   - database: The new file's connection.
    /// - Throws: An error of SQLite.
    private static func insert(_ item: IndexedEntry, rowID: Int, into database: Database) throws {
        let entry = item.entry
        try database.execute(
            sql: """
                INSERT INTO entry (id, spelling, kind, context, detail, detail_ai, sense, sort)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                rowID, entry.spelling, entry.kind.code, entry.context, entry.detail,
                entry.isDetailFromAI, PronunciationTag.text(of: entry.sense), rowID,
            ]
        )
        for key in Set(item.keys.map(StoredKey.init)).sorted().map(\.text) {
            try database.execute(
                sql: "INSERT INTO entry_key (key, entry_id) VALUES (?, ?)", arguments: [key, rowID])
        }
        if FullText.indexes(entry) {
            try database.execute(
                sql: "INSERT INTO entry_fts (rowid, spelling, context) VALUES (?, ?, ?)",
                arguments: [
                    rowID, FullText.columnText(entry.spelling), FullText.contextText(of: entry),
                ])
        }
    }

    /// Inserts an entry's pronunciations in position order, each with its sources and a row for
    /// each reference (REQ-DB-4, REQ-DB-10).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - entryID: Its row id.
    ///   - lastID: The row id of the pronunciation written before these.
    ///   - sourceIDs: Each source's row id.
    ///   - database: The new file's connection.
    /// - Returns: The row id of the last pronunciation written.
    /// - Throws: An error of SQLite.
    private static func insertPronunciations(
        of entry: Entry,
        entryID: Int,
        after lastID: Int,
        sourceIDs: [SourceCode: Int],
        into database: Database
    ) throws -> Int {
        var pronID = lastID
        for (index, pron) in entry.pronunciations.enumerated() {
            pronID += 1
            try database.execute(
                sql: """
                    INSERT INTO pron
                        (id, entry_id, position, ipa, lang, label, note, confidence, reviewed,
                        written, traditional)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    pronID, entryID, index + 1, pron.ipa, pron.language.code, pron.label.code,
                    pron.note, pron.confidence, pron.reviewed, pron.written?.text,
                    pron.written?.traditional,
                ])
            let sources = Set(pron.sources).sorted { first, second in
                sourceIDs[first, default: 0] < sourceIDs[second, default: 0]
            }
            for source in sources {
                let references = pron.references.filter { $0.source == source }.map(\.text)
                for reference in references.isEmpty ? [""] : references {
                    try database.execute(
                        sql: "INSERT INTO pron_source (pron_id, source_id, ref) VALUES (?, ?, ?)",
                        arguments: [pronID, sourceIDs[source], reference])
                }
            }
        }
        return pronID
    }
}
