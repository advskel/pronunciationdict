/// The schema of the dictionary file, word for word as `04` §3 writes it (REQ-DB-1, REQ-DB-10).
///
/// Only the indentation inside each statement differs from `04` §3, to suit the linters.
internal enum DictionarySchema {
    /// The statement that creates the table of rare names, which a file of its own has too while
    /// they are gathered (REQ-DB-11).
    internal static let rareNameTable = """
        CREATE TABLE rare_name (
            key TEXT PRIMARY KEY, spelling TEXT, popularity INTEGER NOT NULL, detail TEXT,
            ipa TEXT NOT NULL, confidence REAL, lang TEXT, native_ipa TEXT, written TEXT,
            traditional TEXT, native_sources TEXT, native_reviewed INTEGER NOT NULL) WITHOUT ROWID
        """

    /// The statements that create the schema, in order.
    internal static let statements: [String] = [
        "CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID",
        """
        CREATE TABLE source (
            id INTEGER PRIMARY KEY, code TEXT NOT NULL UNIQUE, name TEXT NOT NULL,
            rank INTEGER NOT NULL, license TEXT NOT NULL, url TEXT NOT NULL,
            version TEXT NOT NULL, credit TEXT NOT NULL)
        """,
        """
        CREATE TABLE entry (
            id INTEGER PRIMARY KEY, spelling TEXT NOT NULL, kind TEXT NOT NULL,
            context TEXT NOT NULL DEFAULT '', detail TEXT,
            detail_ai INTEGER NOT NULL DEFAULT 0, sense TEXT, sort INTEGER NOT NULL)
        """,
        """
        CREATE TABLE entry_key (
            key TEXT NOT NULL, entry_id INTEGER NOT NULL REFERENCES entry(id),
            PRIMARY KEY (key, entry_id)) WITHOUT ROWID
        """,
        """
        CREATE TABLE pron (
            id INTEGER PRIMARY KEY, entry_id INTEGER NOT NULL REFERENCES entry(id),
            position INTEGER NOT NULL, ipa TEXT NOT NULL, lang TEXT NOT NULL,
            label TEXT NOT NULL, note TEXT, confidence REAL NOT NULL,
            reviewed INTEGER NOT NULL DEFAULT 1, written TEXT, traditional TEXT)
        """,
        "CREATE INDEX pron_entry ON pron(entry_id, position)",
        """
        CREATE TABLE pron_source (
            pron_id INTEGER NOT NULL REFERENCES pron(id),
            source_id INTEGER NOT NULL REFERENCES source(id),
            ref TEXT NOT NULL DEFAULT '',
            PRIMARY KEY (pron_id, source_id, ref)) WITHOUT ROWID
        """,
        """
        CREATE TABLE search_key (
            key TEXT PRIMARY KEY, popularity INTEGER NOT NULL, display TEXT NOT NULL,
            listed INTEGER NOT NULL DEFAULT 1) WITHOUT ROWID
        """,
        rareNameTable,
        """
        CREATE VIRTUAL TABLE entry_fts USING fts5(
            spelling, context, content='',
            tokenize='unicode61 remove_diacritics 2', prefix='2 3')
        """,
    ]
}
