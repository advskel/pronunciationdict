import Foundation
import GRDB
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the writer (`04` §3).
@Suite(.temporaryFolder)
internal struct DictionaryWriterTests {
    /// The variable that names where the sample tool keeps its file.
    private static let sampleVariable = "PRONOUNCE_STORE_SAMPLE"

    /// The repository's folder, found from this file's place in it.
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// Collapses runs of white space, so that statements compare by their words.
    ///
    /// - Parameter text: A statement.
    /// - Returns: The statement with single spaces and no space after `(` or before `)`.
    private static func squeezed(_ text: String) -> String {
        let spaced = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let opened = spaced.replacingOccurrences(of: "( ", with: "(")
        return opened.replacingOccurrences(of: " )", with: ")")
    }

    /// The statements of the schema block in `04` §3.
    ///
    /// - Returns: Each statement, squeezed, without its semicolon.
    /// - Throws: An error if the spec cannot be read.
    private static func specStatements() throws -> [String] {
        let spec = try String(
            contentsOf: root.appendingPathComponent("docs/spec/04-data-model.md"), encoding: .utf8)
        let section = try #require(spec.components(separatedBy: "## 3. The dictionary file").last)
        let block = try #require(section.components(separatedBy: "```sql").dropFirst().first)
        let sql = try #require(block.components(separatedBy: "```").first)
        return sql.components(separatedBy: ";").map(squeezed).filter { !$0.isEmpty }
    }

    /// Opens a written file for a look inside, read-only.
    ///
    /// - Parameter url: The file.
    /// - Returns: The connection.
    /// - Throws: An error if it cannot be opened.
    internal static func open(_ url: URL) throws -> DatabaseQueue {
        var configuration = Configuration()
        configuration.readonly = true
        return try DatabaseQueue(path: url.path, configuration: configuration)
    }

    /// The error writing some contents throws.
    ///
    /// - Parameter contents: The contents.
    /// - Returns: The error, or nil when the write succeeds.
    /// - Throws: An error if the temporary folder cannot be made.
    internal static func error(writing contents: DictionaryContents) throws -> DictionaryWriteError?
    {
        let url = try SampleDictionary.newURL()
        do {
            try DictionaryWriter.write(contents, to: url)
            return nil
        } catch {
            return error
        }
    }

    @Test
    internal func `REQ-DB-1 the file has the schema as 04 writes it`() throws {
        let queue = try Self.open(try SampleDictionary.written())
        let stored = try queue.read { database in
            try String.fetchAll(
                database,
                sql: """
                    SELECT sql FROM sqlite_master WHERE name IN (
                        'meta', 'source', 'entry', 'entry_key', 'pron', 'pron_entry',
                        'pron_source', 'search_key', 'rare_name', 'entry_fts') ORDER BY rowid
                    """)
        }
        let spec = try Self.specStatements()
        // VACUUM rewrites sqlite_master, so the stored statements are compared in any order.
        #expect(stored.map(Self.squeezed).sorted() == spec.sorted())
        #expect(DictionarySchema.statements.map(Self.squeezed) == spec)
    }

    @Test
    internal func `REQ-ENT-8 no column holds a respelling`() throws {
        let queue = try Self.open(try SampleDictionary.written())
        let columns = try queue.read { database in
            try String.fetchAll(
                database,
                sql: """
                    SELECT p.name FROM sqlite_master m, pragma_table_info(m.name) p
                    WHERE m.type = 'table'
                    """)
        }
        #expect(!columns.isEmpty)
        #expect(columns.allSatisfy { !$0.lowercased().contains("respell") })
    }

    @Test
    internal func `REQ-DB-2 meta holds the schema version, data version, license, and counts`()
        throws
    {
        let queue = try Self.open(try SampleDictionary.written())
        let meta = try queue.read { database in
            let rows = try Row.fetchAll(database, sql: "SELECT key, value FROM meta ORDER BY key")
            return rows.map { row in
                "\(row["key"] as String)=\(row["value"] as String)"
            }
        }
        #expect(
            meta == [
                "data_version=2026-12-13", "entry_count=9", "license=CC-BY-SA-4.0", "pron_count=10",
                "schema_version=5",
            ])
    }

    @Test
    internal func `REQ-DB-4 entries are numbered in sort order and pronunciations by position`()
        throws
    {
        let queue = try Self.open(try SampleDictionary.written())
        let rows = try queue.read { database in
            try String.fetchAll(
                database,
                sql: """
                    SELECT entry.id || ' ' || entry.sort || ' ' || pron.position || ' ' || pron.ipa
                    FROM entry JOIN pron ON pron.entry_id = entry.id
                    WHERE entry.spelling = 'lead' ORDER BY pron.position
                    """)
        }
        #expect(rows == ["1 1 1 lid", "1 1 2 lɛd"])
    }

    @Test
    internal func `REQ-DB-6 the full-text table holds folded words of the entries it indexes`()
        throws
    {
        let queue = try Self.open(try SampleDictionary.written())
        let indexed = try queue.read { database in
            try String.fetchAll(
                database,
                sql: """
                    SELECT entry.spelling || '/' || entry.kind FROM entry_fts
                    JOIN entry ON entry.id = entry_fts.rowid WHERE entry_fts MATCH ?
                    ORDER BY entry.sort
                    """,
                arguments: ["\"peabody\"* OR \"jordan\"* OR \"ice\"* OR \"duesseldorf\""])
        }
        // A one-word name has no context and stays out; a two-word word goes in (REQ-DB-6).
        #expect(indexed == ["ice cream/word", "Peabody/place", "Düsseldorf/place"])
    }

    @Test
    internal func `REQ-DB-7 the same input gives the same bytes in any order`() throws {
        let contents = try SampleDictionary.contents()
        let shuffled = DictionaryContents(
            dataVersion: contents.dataVersion,
            sources: contents.sources.reversed(),
            entries: contents.entries.reversed(),
            searchKeys: contents.searchKeys.reversed()
        )
        let first = try Data(contentsOf: try SampleDictionary.written(contents))
        let second = try Data(contentsOf: try SampleDictionary.written(contents))
        let third = try Data(contentsOf: try SampleDictionary.written(shuffled))
        #expect(first == second)
        #expect(first == third)
    }

    @Test
    internal func `REQ-DB-7 the file stays in rollback-journal mode and is vacuumed`() throws {
        let queue = try Self.open(try SampleDictionary.written())
        let (mode, free) = try queue.read { database in
            (
                try String.fetchOne(database, sql: "PRAGMA journal_mode"),
                try Int.fetchOne(database, sql: "PRAGMA freelist_count")
            )
        }
        #expect(mode == "delete")
        #expect(free == 0)
    }

    @Test
    internal func `REQ-DB-10 each reference of a source is a row of its own`() throws {
        let queue = try Self.open(try SampleDictionary.written())
        let rows = try queue.read { database in
            try String.fetchAll(
                database,
                sql: """
                    SELECT source.code || ':' || pron_source.ref FROM pron_source
                    JOIN source ON source.id = pron_source.source_id
                    JOIN pron ON pron.id = pron_source.pron_id
                    JOIN entry ON entry.id = pron.entry_id
                    WHERE entry.spelling IN ('Jordan', 'lead') ORDER BY entry.sort, pron_source.ref
                    """)
        }
        #expect(
            rows == [
                "cmudict:", "cmudict:", "wikipedia:Jordan (given name)",
                "wikipedia:Jordan (surname)",
            ])
    }

    @Test
    internal func `REQ-SEC-4 quotes, SQL, and full-text syntax in text stay data`() throws {
        let nasty = "Bobby'); DROP TABLE entry;-- \"x\" OR y* NEAR(a b)"
        let pron = try SampleDictionary.cmudictPron("ˈbɑbi", label: .common, note: nil)
        let contents = try SampleDictionary.contents(of: [
            EntrySpec(
                spelling: nasty,
                kind: .topic,
                context: "\"quoted\" AND context:here",
                sort: 1,
                keys: ["bobbydroptableentry"],
                prons: [pron]
            )
        ])
        let url = try SampleDictionary.written(contents)
        let queue = try Self.open(url)
        let stored = try queue.read { database in
            try Row.fetchOne(database, sql: "SELECT spelling, context FROM entry")
        }
        #expect(stored?["spelling"] == nasty)
        #expect(stored?["context"] == "\"quoted\" AND context:here")
    }

    @Test
    internal func `REQ-DB-4 the writer refuses input it cannot write consistently`() throws {
        let good = try SampleDictionary.contents()
        let entry = good.entries[0]
        #expect(try Self.error(writing: good.replacing(dataVersion: "")) == .emptyDataVersion)
        #expect(
            try Self.error(writing: good.replacing(sources: good.sources + [good.sources[0]]))
                == .duplicateSource(SampleDictionary.cmudict))
        #expect(
            try Self.error(writing: good.replacing(sources: [good.sources[0]]))
                == .unknownSource(SampleDictionary.wikipedia))
        let keyless = IndexedEntry(entry: entry.entry, sort: entry.sort, keys: [])
        #expect(
            try Self.error(
                writing: good.replacing(entries: [keyless] + good.entries.dropFirst()))
                == .missingKey(entry.entry.spelling))
        let twice = IndexedEntry(entry: entry.entry, sort: good.entries[1].sort, keys: entry.keys)
        #expect(
            try Self.error(
                writing: good.replacing(entries: [twice] + good.entries.dropFirst()))
                == .sortGivenTwice(good.entries[1].sort))
        let extra = SearchKeyRow(key: "nothing", popularity: 1, display: "nothing")
        #expect(
            try Self.error(writing: good.replacing(searchKeys: good.searchKeys + [extra]))
                == .searchKeysDoNotMatch("nothing"))
        let fewer = good.searchKeys.filter { $0.key != "lead" }
        #expect(
            try Self.error(writing: good.replacing(searchKeys: fewer))
                == .searchKeysDoNotMatch("lead"))
        for popularity in [0, 256] {
            let rows = good.searchKeys.map { row in
                row.key == "lead"
                    ? SearchKeyRow(key: "lead", popularity: popularity, display: "lead") : row
            }
            #expect(
                try Self.error(writing: good.replacing(searchKeys: rows))
                    == .popularityOutOfRange("lead"))
        }
    }

    @Test
    internal func `REQ-PIPE-3 the writer never writes over a file, and reports SQLite's failure`()
        throws
    {
        let url = try SampleDictionary.written()
        #expect(throws: DictionaryWriteError.fileExists(url.path)) {
            try DictionaryWriter.write(try SampleDictionary.contents(), to: url)
        }
        let nowhere = url.deletingLastPathComponent().appendingPathComponent("no/such/file")
        #expect {
            try DictionaryWriter.write(try SampleDictionary.contents(), to: nowhere)
        } throws: { error in
            guard case .database = error as? DictionaryWriteError else {
                return false
            }
            return true
        }
    }

    /// Keeps a sample file for a look with `sqlite3` (PLAN.md M4, manual verification).
    ///
    /// A tool, not a test of a requirement (R1-14): it runs only when `PRONOUNCE_STORE_SAMPLE`
    /// names a path, and is skipped otherwise. It writes the sample there and checks that the
    /// file reads back.
    ///
    /// - Throws: An error if writing or reading the sample fails.
    @Test(.enabled(if: ProcessInfo.processInfo.environment[Self.sampleVariable] != nil))
    internal func `the sample can be kept for a look with sqlite3`() throws {
        let path = try #require(ProcessInfo.processInfo.environment[Self.sampleVariable])
        try? FileManager.default.removeItem(atPath: path)
        let url = URL(fileURLWithPath: path)
        try DictionaryWriter.write(try SampleDictionary.contents(), to: url)
        #expect(try DictionaryCheck.problems(in: url).isEmpty)
    }
}
