import Foundation
import GRDB

/// The whole-file check of a dictionary file, used by the pipeline and the tests, never by the
/// app (D-120): the build's checks (REQ-OUT-1) and the comparison of two files by their schema
/// and rows (REQ-DB-7, D-94).
public enum DictionaryCheck {
    /// What the rows of `rare_name` hold.
    private struct RareNames {
        /// How many there are.
        var count = 0

        /// How many pronunciations they have.
        var pronunciations = 0

        /// Why some are refused.
        var problems: [String] = []
    }

    /// The tables compared, each with the columns that order its rows.
    ///
    /// The full-text table is compared through its words (`indexWords`) and then through
    /// `entry_fts_docsize`, which holds each indexed row and its token counts, and not through
    /// its segments, whose bytes may change with the SQLite version (D-94, R1-8).
    private static let comparedTables: [(table: String, order: String)] = [
        ("meta", "key"),
        ("source", "id"),
        ("entry", "id"),
        ("entry_key", "key, entry_id"),
        ("pron", "id"),
        ("pron_source", "pron_id, source_id, ref"),
        ("search_key", "key"),
        ("rare_name", "key"),
    ]

    /// The full-text table's row sizes, compared after its words.
    private static let indexSizes = (table: "entry_fts_docsize", order: "id")

    /// Finds what breaks the rules of REQ-OUT-1 in a file: an entry without a pronunciation or a
    /// key, a row the entry model refuses (an `en-US` pronunciation that is not valid among
    /// them), and counts in `meta` that differ from the rows.
    ///
    /// - Parameter url: The file.
    /// - Returns: Each problem in plain words, in row order; empty when the file passes.
    /// - Throws: `DictionaryReadError` when the file is missing, is not a dictionary, or has
    ///   another schema version (REQ-DB-3), or for an error of SQLite.
    public static func problems(in url: URL) throws(DictionaryReadError) -> [String] {
        let reader = try DictionaryReader(url: url)
        let facts = reader.facts
        do {
            return try reader.queue.read { database in
                var found = try spellings(database, without: "pron").map { spelling in
                    "\(spelling) has no pronunciation"
                }
                found += try spellings(database, without: "entry_key").map { "\($0) has no key" }
                found += try damagedEntries(database)
                let rare = try rareNames(database)
                found += rare.problems
                let entries = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM entry") ?? 0
                let prons = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM pron") ?? 0
                let allEntries = entries + rare.count
                let allProns = prons + rare.pronunciations
                if allEntries != facts.entryCount || allProns != facts.pronCount {
                    found.append(
                        "meta counts \(facts.entryCount) entries and \(facts.pronCount) "
                            + "pronunciations, but the file has \(allEntries) and \(allProns)")
                }
                return found
            }
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// Reads every rare name through the entry model, one row at a time, since there are millions
    /// (REQ-OUT-1, REQ-DB-11).
    ///
    /// - Parameter database: The connection.
    /// - Returns: How many there are, how many pronunciations they have, and why each that the
    ///   entry model refuses is refused, in key order.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type, or an error of
    ///   SQLite.
    private static func rareNames(_ database: Database) throws -> RareNames {
        var names = RareNames()
        let rows = try Row.fetchCursor(
            database, sql: "SELECT \(RareName.columns) FROM rare_name ORDER BY key")
        while let row = try rows.next() {
            names.count += 1
            let name = try RareName(row: row)
            do {
                names.pronunciations += try name.entry().pronunciations.count
            } catch {
                names.problems.append("\(error)")
            }
        }
        return names
    }

    /// The spellings of the entries that no row of a table refers to (REQ-OUT-1).
    ///
    /// - Parameters:
    ///   - database: The connection.
    ///   - table: `pron` or `entry_key`, whose `entry_id` column refers to entries.
    /// - Returns: The spellings, in row order.
    /// - Throws: An error of SQLite.
    private static func spellings(_ database: Database, without table: String) throws -> [String] {
        // NOT IN builds one temporary index; a correlated NOT EXISTS would scan `entry_key`, which
        // has no index on `entry_id`, once for every entry.
        try String.fetchAll(
            database,
            sql: "SELECT spelling FROM entry WHERE id NOT IN (SELECT entry_id FROM \(table))"
                + " ORDER BY id"
        )
    }

    /// The entries the entry model refuses, an `en-US` pronunciation that is not valid among
    /// them (REQ-OUT-1, REQ-ENT-4).
    ///
    /// - Parameter database: The connection.
    /// - Returns: Why each is refused, in row order.
    /// - Throws: An error of SQLite.
    private static func damagedEntries(_ database: Database) throws -> [String] {
        let rows = try Row.fetchAll(
            database, sql: "SELECT \(EntryLoader.entryColumns) FROM entry ORDER BY id")
        var found: [String] = []
        for row in rows {
            do {
                _ = try EntryLoader.entry(database, row: row)
            } catch let error as DictionaryReadError {
                found.append("\(error)")
            }
        }
        return found
    }

    /// A file's schema and rows, one line each, in a fixed order, so that two files compare by
    /// their contents and not their bytes (REQ-DB-7, D-94).
    ///
    /// The rows include each word of the full-text index with its row, column, and place, which
    /// the contentless table keeps nowhere else (REQ-DB-6, R1-8).
    ///
    /// - Parameter url: The file.
    /// - Returns: The lines.
    /// - Throws: `DictionaryReadError` when the file cannot be opened as a dictionary, or for an
    ///   error of SQLite.
    public static func contents(of url: URL) throws(DictionaryReadError) -> [String] {
        let reader = try DictionaryReader(url: url)
        do {
            // Not `read`: listing the index's words needs a temporary table, which a read-only
            // file allows but GRDB's read-only access does not. The file itself stays read-only.
            return try reader.queue.inDatabase { database in
                var lines: [String] = []
                let schema = try Row.fetchAll(
                    database,
                    sql: "SELECT type, name, sql FROM sqlite_master ORDER BY type, name")
                for row in schema {
                    lines.append("schema: " + line(of: row))
                }
                for (table, order) in comparedTables {
                    lines += try tableLines(database, table: table, order: order)
                }
                lines += try indexWords(database)
                lines += try tableLines(
                    database, table: indexSizes.table, order: indexSizes.order)
                return lines
            }
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// A table's rows, one line each.
    ///
    /// - Parameters:
    ///   - database: The connection.
    ///   - table: The table, one of this check's own names.
    ///   - order: The columns that order its rows.
    /// - Returns: The lines, each starting with the table's name.
    /// - Throws: An error of SQLite.
    private static func tableLines(_ database: Database, table: String, order: String) throws
        -> [String]
    {
        let rows = try Row.fetchCursor(database, sql: "SELECT * FROM \(table) ORDER BY \(order)")
        return try Array(rows.map { "\(table): " + line(of: $0) })
    }

    /// Each word of the full-text index, with its row, column, and place, one line each in that
    /// order (REQ-DB-6, R1-8).
    ///
    /// SQLite's `fts5vocab` table lists them in its `instance` form, made in the temporary
    /// schema so that the file is not written.
    ///
    /// - Parameter database: The connection.
    /// - Returns: The lines.
    /// - Throws: An error of SQLite.
    private static func indexWords(_ database: Database) throws -> [String] {
        try database.execute(
            sql: """
                CREATE VIRTUAL TABLE temp.entry_fts_words
                USING fts5vocab(main, entry_fts, instance)
                """)
        let rows = try Row.fetchAll(
            database,
            sql: """
                SELECT doc, col, offset, term FROM temp.entry_fts_words
                ORDER BY doc, col, offset
                """)
        try database.execute(sql: "DROP TABLE temp.entry_fts_words")
        return rows.map { "entry_fts words: " + line(of: $0) }
    }

    /// Compares two files by their schema and rows (REQ-DB-7).
    ///
    /// - Parameters:
    ///   - first: One file.
    ///   - second: The other.
    /// - Returns: The first line that differs, in plain words, or nil when they are the same.
    /// - Throws: `DictionaryReadError` when either cannot be read.
    public static func firstDifference(between first: URL, and second: URL)
        throws(DictionaryReadError) -> String?
    {
        let one = try contents(of: first)
        let two = try contents(of: second)
        for (left, right) in zip(one, two) where left != right {
            return "\(first.lastPathComponent) has \(left) where "
                + "\(second.lastPathComponent) has \(right)"
        }
        guard one.count == two.count else {
            return "\(first.lastPathComponent) has \(one.count) lines of schema and rows, "
                + "\(second.lastPathComponent) has \(two.count)"
        }
        return nil
    }

    /// Writes one row as text: each value by its storage, a blob in hexadecimal.
    ///
    /// - Parameter row: The row.
    /// - Returns: The values, separated by " | ".
    private static func line(of row: Row) -> String {
        row.databaseValues.map { value in
            switch value.storage {
            case .null:
                "NULL"

            case .int64(let number):
                String(number)

            case .double(let number):
                String(number)

            case .string(let text):
                "'\(text)'"

            case .blob(let data):
                "x'" + data.map { String(format: "%02x", $0) }.joined() + "'"
            }
        }
        .joined(separator: " | ")
    }
}
