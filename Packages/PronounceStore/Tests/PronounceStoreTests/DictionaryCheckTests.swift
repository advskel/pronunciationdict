import Foundation
import GRDB
import Testing

@testable import PronounceStore

/// Tests of the whole-file check (D-120).
@Suite(.temporaryFolder)
internal struct DictionaryCheckTests {
    /// Writes the sample, then changes it with one statement.
    ///
    /// - Parameter sql: The statement.
    /// - Returns: The changed file.
    /// - Throws: An error when writing or changing fails.
    private static func damaged(_ sql: String) throws -> URL {
        let url = try SampleDictionary.written()
        let queue = try DatabaseQueue(path: url.path)
        try queue.write { database in
            try database.execute(sql: sql)
        }
        try queue.close()
        return url
    }

    @Test
    internal func `D-120 a written file passes the build's check`() throws {
        #expect(try DictionaryCheck.problems(in: SampleDictionary.written()).isEmpty)
    }

    @Test
    internal func `REQ-OUT-1 an entry without a pronunciation is found`() throws {
        let pronOfLodz =
            "SELECT pron.id FROM pron JOIN entry ON entry.id = pron.entry_id "
            + "WHERE entry.spelling = 'Łódź'"
        let url = try Self.damaged(
            "DELETE FROM pron_source WHERE pron_id IN (\(pronOfLodz)); "
                + "DELETE FROM pron WHERE id IN (\(pronOfLodz))")
        let problems = try DictionaryCheck.problems(in: url)
        #expect(problems.contains("Łódź has no pronunciation"))
        #expect(problems.contains { $0.hasPrefix("meta counts") })
    }

    @Test
    internal func `REQ-OUT-1 an entry without a key is found`() throws {
        let url = try Self.damaged(
            "DELETE FROM entry_key WHERE entry_id = (SELECT id FROM entry WHERE spelling = 'Łódź')"
        )
        #expect(try DictionaryCheck.problems(in: url) == ["Łódź has no key"])
    }

    @Test
    internal func `REQ-OUT-1 an invalid American pronunciation is found`() throws {
        let url = try Self.damaged("UPDATE pron SET ipa = 'ˈˈpibədi' WHERE id = 1")
        let problems = try DictionaryCheck.problems(in: url)
        #expect(problems.count == 1)
        #expect(problems.first?.contains("pron 1") == true)
    }

    @Test
    internal func `REQ-DB-7 two files of the same contents compare equal`() throws {
        let first = try SampleDictionary.written()
        let second = try SampleDictionary.written()
        #expect(try DictionaryCheck.firstDifference(between: first, and: second) == nil)
        #expect(try DictionaryCheck.contents(of: first).contains { $0.hasPrefix("schema: ") })
    }

    @Test
    internal func `REQ-DB-7 a changed row or a missing row is reported`() throws {
        let first = try SampleDictionary.written()
        let changed = try Self.damaged("UPDATE search_key SET popularity = 7 WHERE key IS NOT NULL")
        let difference = try DictionaryCheck.firstDifference(between: first, and: changed)
        #expect(difference?.contains("search_key") == true)
        let longer = try Self.damaged(
            "INSERT INTO entry_fts (rowid, spelling, context) VALUES (999, '', '')")
        let count = try DictionaryCheck.firstDifference(between: first, and: longer)
        #expect(count?.contains("lines of schema and rows") == true)
        let blobs = try Self.damaged("CREATE TABLE extra (x BLOB)")
        let schema = try DictionaryCheck.firstDifference(between: first, and: blobs)
        #expect(schema?.contains("schema") == true)
    }

    @Test
    internal func `REQ-DB-7 a changed full-text word is a difference (R1-8)`() throws {
        let first = try SampleDictionary.written()
        // Łódź is the sixth entry in `sort` order; the same number of words, but other words.
        let changed = try Self.damaged(
            "INSERT INTO entry_fts (entry_fts, rowid, spelling, context) "
                + "VALUES ('delete', 6, 'lodz', 'lodz poland'); "
                + "INSERT INTO entry_fts (rowid, spelling, context) "
                + "VALUES (6, 'wxyz', 'wxyz qwerty')")
        let difference = try DictionaryCheck.firstDifference(between: first, and: changed)
        #expect(difference?.contains("entry_fts words: 6 | 'context' | 0 | 'lodz'") == true)
        #expect(
            try DictionaryCheck.contents(of: first).contains(
                "entry_fts words: 6 | 'spelling' | 0 | 'lodz'"))
    }

    @Test
    internal func `REQ-DB-7 the whole-file check leaves the file as it was (R1-8)`() throws {
        let url = try SampleDictionary.written()
        let before = try Data(contentsOf: url)
        _ = try DictionaryCheck.contents(of: url)
        _ = try DictionaryCheck.contents(of: url)
        #expect(try Data(contentsOf: url) == before)
    }

    @Test
    internal func `REQ-OUT-1 a value of the wrong type is a problem, not a crash (R1-9)`() throws {
        let url = try Self.damaged("UPDATE pron SET confidence = 'high' WHERE id = 1")
        let problems = try DictionaryCheck.problems(in: url)
        #expect(problems.count == 1)
        #expect(problems.first?.contains("pron.confidence") == true)
    }

    @Test
    internal func `REQ-DB-3 a file that is not a dictionary is refused`() throws {
        let url = try SampleDictionary.newURL()
        try Data("version https://git-lfs.github.com/spec/v1\n".utf8).write(to: url)
        #expect(throws: DictionaryReadError.self) {
            try DictionaryCheck.problems(in: url)
        }
        #expect(throws: DictionaryReadError.self) {
            try DictionaryCheck.contents(of: url)
        }
    }
}
