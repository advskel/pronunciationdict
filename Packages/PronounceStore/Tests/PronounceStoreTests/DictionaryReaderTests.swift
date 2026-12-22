import Foundation
import GRDB
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the reader (`04` §4).
@Suite(.temporaryFolder)
internal struct DictionaryReaderTests {
    /// Opens the sample dictionary, written to a new file.
    ///
    /// - Returns: The reader.
    /// - Throws: An error if writing or opening fails.
    internal static func sample() throws -> DictionaryReader {
        try DictionaryReader(url: try SampleDictionary.written())
    }

    /// Writes the sample, then changes it with some SQL.
    ///
    /// - Parameter sql: The change.
    /// - Returns: The changed file.
    /// - Throws: An error if writing or changing fails.
    internal static func changed(_ sql: String) throws -> URL {
        let url = try SampleDictionary.written()
        let queue = try DatabaseQueue(path: url.path)
        try queue.write { database in
            try database.execute(sql: sql)
        }
        try queue.close()
        return url
    }

    /// The error opening a file throws.
    ///
    /// - Parameter url: The file.
    /// - Returns: The error, or nil when it opens.
    internal static func error(opening url: URL) -> DictionaryReadError? {
        do {
            _ = try DictionaryReader(url: url)
            return nil
        } catch {
            return error
        }
    }

    /// The error a read throws.
    ///
    /// - Parameter read: The read.
    /// - Returns: The error, or nil when the read succeeds or throws an error of another type.
    internal static func error(_ read: () async throws -> Void) async -> DictionaryReadError? {
        do {
            try await read()
            return nil
        } catch {
            return error as? DictionaryReadError
        }
    }

    /// Each entry as one line: spelling, kind, context, and each pronunciation with its sources
    /// and references.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The lines.
    private static func lines(_ entries: [Entry]) -> [String] {
        entries.map { entry in
            let prons = entry.pronunciations.map { pron in
                let refs = pron.references.map(\.text).joined(separator: "+")
                let sources = pron.sources.map(\.rawValue).joined(separator: ",")
                return "\(pron.ipa)[\(pron.label.code);\(pron.note ?? "");\(sources);\(refs)]"
            }
            return "\(entry.spelling)|\(entry.kind.code)|\(entry.context)|"
                + prons.joined(separator: " ")
        }
    }

    @Test
    internal func `REQ-READ-1 entries for a key come in sort and position order`() async throws {
        let reader = try Self.sample()
        #expect(
            Self.lines(try await reader.entries(forKey: "peabody")) == [
                "Peabody|name||ˈpibɑdi[common;;cmudict;]",
                "Peabody|place|Peabody, Massachusetts|"
                    + "ˈpibədi[local;;wikipedia;Peabody, Massachusetts]",
            ])
        #expect(
            Self.lines(try await reader.entries(forKey: "lead")) == [
                "lead|word||lid[common;verb;cmudict;] lɛd[also;noun: metal;cmudict;]"
            ])
        #expect(try await reader.entries(forKey: "peabodyma").map(\.kind) == [.place])
        #expect(try await reader.entries(forKey: "nothing").isEmpty)
        #expect(try await reader.entries(forKey: "").isEmpty)
    }

    @Test
    internal func `REQ-DB-10 a pronunciation's references come back with it`() async throws {
        let jordan = try await Self.sample().entries(forKey: "jordan")
        #expect(
            jordan.first?.pronunciations.first?.references
                == [
                    SourceReference(
                        source: SampleDictionary.wikipedia, text: "Jordan (given name)"),
                    SourceReference(source: SampleDictionary.wikipedia, text: "Jordan (surname)"),
                ])
        #expect(jordan.first?.pronunciations.first?.sources == [SampleDictionary.wikipedia])
    }

    @Test
    internal func `REQ-READ-2 all search keys come back in key order`() async throws {
        let rows = try await Self.sample().searchKeys()
        #expect(rows.count == 14)
        #expect(rows.map(\.key) == rows.map(\.key).sorted())
        #expect(
            rows.first
                == SearchKeyRow(key: "conanobrien", popularity: 100, display: "Conan O'Brien"))
    }

    @Test
    internal func `REQ-READ-3 every query word matches as a prefix, in sort order`() async throws {
        let reader = try Self.sample()
        // The spellings and kinds a query finds.
        func found(_ query: String, limit: Int? = nil) async throws -> [String] {
            let entries = try await reader.fullTextMatches(for: query, limit: limit)
            return entries.map { entry in "\(entry.spelling)/\(entry.kind.code)" }
        }
        #expect(try await found("peab mass") == ["Peabody/place"])
        #expect(try await found("mass") == ["Peabody/place", "Martha's Vineyard/place"])
        #expect(try await found("mass", limit: 1) == ["Peabody/place"])
        #expect(try await found("ice cr") == ["ice cream/word"])
        #expect(try await found("peabody nothing").isEmpty)
        #expect(try await found("' - ,").isEmpty)
    }

    @Test
    internal func `D-90 folded words find letters and apostrophes the tokenizer alone misses`()
        async throws
    {
        let reader = try Self.sample()
        #expect(try await reader.fullTextMatches(for: "lod pol").map(\.spelling) == ["Łódź"])
        #expect(
            try await reader.fullTextMatches(for: "obrien").map(\.spelling) == ["Conan O'Brien"])
        #expect(
            try await reader.fullTextMatches(for: "marthas vin").map(\.spelling)
                == ["Martha's Vineyard"])
        #expect(
            try await reader.fullTextMatches(for: "Duesseldorf germ").map(\.spelling)
                == ["Düsseldorf"])
    }

    @Test
    internal func `REQ-SEC-4 full-text syntax in a query stays data`() async throws {
        let reader = try Self.sample()
        // Each query with what it finds when its syntax is only text: its words, each a prefix
        // that must match (R1-14). As syntax, most would find something else or fail.
        let expected: [(query: String, found: [String])] = [
            ("\"peab", ["Peabody"]),
            ("peab* mass^", ["Peabody"]),
            ("^peab -mass", ["Peabody"]),
            ("peab* OR mass", []),
            ("peab* AND mass", []),
            ("NEAR(peab mass)", []),
            ("spelling:peab", []),
            ("{spelling context}:peab", []),
            ("peab\" OR \"x", []),
            ("mass NOT peab", []),
        ]
        for (query, found) in expected {
            let entries = try await reader.fullTextMatches(for: query)
            #expect(entries.map(\.spelling) == found, "\(query)")
        }
    }

    @Test
    internal func `REQ-DB-3 a cancelled read is not a dictionary problem (R1-10)`() async throws {
        let reader = try Self.sample()
        let outcomes = await Task {
            withUnsafeCurrentTask { task in
                task?.cancel()
            }
            var errors: [DictionaryReadError?] = []
            errors.append(await Self.error { _ = try await reader.entries(forKey: "lead") })
            errors.append(await Self.error { _ = try await reader.searchKeys() })
            errors.append(
                await Self.error { _ = try await reader.searchKeys(after: nil, limit: 1) })
            errors.append(
                await Self.error { _ = try await reader.searchKeys(startingWith: "j", limit: 1) })
            errors.append(await Self.error { _ = try await reader.fullTextMatches(for: "mass") })
            errors.append(await Self.error { _ = try await reader.sources() })
            return errors
        }
        .value
        #expect(outcomes == Array(repeating: .cancelled, count: outcomes.count))
        #expect(!DictionaryReadError.cancelled.isNewerSchemaVersion)
        // The reader is still good for a read that is not cancelled.
        #expect(try await reader.entries(forKey: "lead").count == 1)
    }

    @Test
    internal func `REQ-READ-4 sources come back in rank order`() async throws {
        let sources = try await Self.sample().sources()
        #expect(sources == SampleDictionary.sources.sorted { $0.rank < $1.rank })
    }

    @Test
    internal func `REQ-READ-5 opening reads meta once and keeps its values`() throws {
        let facts = try Self.sample().facts
        #expect(
            facts
                == (try DictionaryFacts(meta: [
                    "schema_version": "2", "data_version": "2026-12-13",
                    "license": "CC-BY-SA-4.0", "entry_count": "9", "pron_count": "10",
                ])))
        #expect(facts.dataVersion == "2026-12-13")
        #expect(facts.entryCount == 9)
        #expect(facts.pronCount == 10)
    }

    @Test
    internal func `REQ-DB-3 a missing file, a non-database, and another schema are refused`() throws
    {
        let missing = try SampleDictionary.newURL()
        #expect(Self.error(opening: missing) == .missing(missing.path))
        let text = try SampleDictionary.newURL()
        try Data("not a database".utf8).write(to: text)
        guard case .notADictionary = Self.error(opening: text) else {
            Issue.record("a text file opened")
            return
        }
        let empty = try SampleDictionary.newURL()
        try DatabaseQueue(path: empty.path).write { database in
            try database.execute(sql: "CREATE TABLE other (x)")
        }
        guard case .notADictionary = Self.error(opening: empty) else {
            Issue.record("a database without meta opened")
            return
        }
        for version in ["1", "3"] {
            let url = try Self.changed(
                "UPDATE meta SET value = '\(version)' WHERE key = 'schema_version'")
            #expect(Self.error(opening: url) == .unsupportedSchemaVersion(version))
        }
        let noVersion = try Self.changed("DELETE FROM meta WHERE key = 'schema_version'")
        #expect(Self.error(opening: noVersion) == .notADictionary("meta has no schema_version"))
        let noCount = try Self.changed("UPDATE meta SET value = 'x' WHERE key = 'entry_count'")
        #expect(Self.error(opening: noCount) == .notADictionary("meta lacks a value of REQ-DB-2"))
    }

    @Test
    internal func `REQ-DB-3 only a higher schema version counts as newer`() {
        #expect(DictionaryReadError.unsupportedSchemaVersion("3").isNewerSchemaVersion)
        #expect(!DictionaryReadError.unsupportedSchemaVersion("0").isNewerSchemaVersion)
        #expect(!DictionaryReadError.unsupportedSchemaVersion("x").isNewerSchemaVersion)
        #expect(!DictionaryReadError.missing("/nowhere").isNewerSchemaVersion)
    }

    @Test
    internal func `REQ-SEC-3 a write through the reader fails`() throws {
        let reader = try Self.sample()
        // A statement that would succeed on a writable file fails as a write to a read-only one,
        // not as a mistake in the SQL (R1-14).
        #expect {
            try reader.queue.write { database in
                try database.execute(sql: "DELETE FROM entry")
            }
        } throws: { error in
            (error as? DatabaseError)?.resultCode == .SQLITE_READONLY
        }
    }

    @Test
    internal func `REQ-READ-1 a damaged row is an error, never an entry`() async throws {
        let damages = [
            "UPDATE entry SET kind = 'alien' WHERE spelling = 'lead'",
            "UPDATE pron SET label = 'alien' WHERE ipa = 'lid'",
            "UPDATE pron SET lang = '' WHERE ipa = 'lid'",
            "UPDATE pron SET ipa = 'xyz' WHERE ipa = 'lid'",
            """
            DELETE FROM pron_source WHERE pron_id IN (SELECT id FROM pron WHERE entry_id = 1);
            DELETE FROM pron WHERE entry_id = 1
            """,
        ]
        for damage in damages {
            let reader = try DictionaryReader(url: try Self.changed(damage))
            await #expect {
                try await reader.entries(forKey: "lead")
            } throws: { error in
                guard case .damaged = error as? DictionaryReadError else {
                    return false
                }
                return true
            }
        }
    }

    @Test
    internal func `REQ-READ-1 a failure of SQLite is reported`() async throws {
        let reader = try DictionaryReader(url: try Self.changed("DROP TABLE entry_key"))
        await #expect {
            try await reader.entries(forKey: "lead")
        } throws: { error in
            guard case .database = error as? DictionaryReadError else {
                return false
            }
            return true
        }
    }
}
