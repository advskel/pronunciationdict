import GRDB
import PronounceKit

/// The numbered migrations of the phone's own data, the only way its schema changes (`04` §5).
extension UserStore {
    /// The migrations: the first creates the three tables of `04` §5, and the second gives a
    /// favorite's row the sound of its card (D-419).
    internal static var migrator: DatabaseMigrator {
        var numbered = DatabaseMigrator()
        numbered.registerMigration(StoreConstants.firstUserMigration) { database in
            try database.execute(
                sql: """
                    CREATE TABLE recent (
                        key TEXT PRIMARY KEY, query TEXT NOT NULL, used_at TEXT NOT NULL
                    ) WITHOUT ROWID;
                    CREATE TABLE favorite (
                        id INTEGER PRIMARY KEY, spelling TEXT NOT NULL, kind TEXT NOT NULL,
                        context TEXT NOT NULL, entries TEXT NOT NULL, added_at TEXT NOT NULL,
                        UNIQUE (spelling, kind, context));
                    CREATE TABLE saved_answer (
                        key TEXT PRIMARY KEY, query TEXT NOT NULL, records TEXT NOT NULL,
                        engines TEXT NOT NULL, updated_at TEXT NOT NULL, used_at TEXT NOT NULL
                    ) WITHOUT ROWID;
                    """)
        }
        numbered.registerMigration(StoreConstants.secondUserMigration, migrate: addSounds)
        return numbered
    }

    /// Migration "2": the column `sound` of `favorite`, in its unique key, filled from each row's
    /// copy (REQ-USR-2, D-419).
    ///
    /// SQLite cannot change a table's constraint, so the table is made anew and its rows copied.
    ///
    /// - Parameter database: The database.
    /// - Throws: `DatabaseError` when a statement fails.
    private static func addSounds(to database: Database) throws {
        try database.execute(
            sql: """
                CREATE TABLE new_favorite (
                    id INTEGER PRIMARY KEY, spelling TEXT NOT NULL, kind TEXT NOT NULL,
                    context TEXT NOT NULL, sound TEXT NOT NULL, entries TEXT NOT NULL,
                    added_at TEXT NOT NULL, UNIQUE (spelling, kind, context, sound));
                INSERT INTO new_favorite
                    SELECT id, spelling, kind, context, '', entries, added_at FROM favorite;
                DROP TABLE favorite;
                ALTER TABLE new_favorite RENAME TO favorite;
                """)
        for row in try Row.fetchAll(database, sql: "SELECT id, entries FROM favorite") {
            let copy = try row.decode(String.self, forColumn: "entries")
            try database.execute(
                sql: "UPDATE favorite SET sound = ? WHERE id = ?",
                arguments: [sound(ofCopy: copy), try row.decode(Int64.self, forColumn: "id")])
        }
    }

    /// The sound a favorite's copy stands for: the IPA of its first entry's first American English
    /// pronunciation (REQ-UI-9, REQ-USR-2).
    ///
    /// - Parameter copy: The copy, as `EntryCopy` writes it.
    /// - Returns: The IPA; empty when the copy cannot be read or has no such pronunciation.
    private static func sound(ofCopy copy: String) -> String {
        let first = (try? EntryCopy.entries(from: copy))?.first
        return first?.pronunciations.first(where: \.language.isAmericanEnglish)?.ipa ?? ""
    }
}
