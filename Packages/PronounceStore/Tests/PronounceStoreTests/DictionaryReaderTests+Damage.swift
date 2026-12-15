import GRDB
import Testing

@testable import PronounceStore

/// Tests of values of the wrong type, which are refused and never crash the reader (REQ-DB-3,
/// REQ-READ-1, R1-9).
extension DictionaryReaderTests {
    /// Whether an error is `damaged`.
    ///
    /// - Parameter error: The error.
    /// - Returns: True for `damaged`.
    private static func isDamaged(_ error: DictionaryReadError) -> Bool {
        guard case .damaged = error else {
            return false
        }
        return true
    }

    @Test
    internal func `REQ-DB-3 a meta value of the wrong type is refused, not a crash (R1-9)`()
        throws
    {
        for rows in ["('schema_version', 1)", "(1, 'x')", "(NULL, 'x')"] {
            let url = try SampleDictionary.newURL()
            try DatabaseQueue(path: url.path).write { database in
                try database.execute(sql: "CREATE TABLE meta (key, value)")
                try database.execute(sql: "INSERT INTO meta VALUES \(rows)")
            }
            guard case .notADictionary = Self.error(opening: url) else {
                Issue.record("a meta of \(rows) opened")
                continue
            }
        }
    }

    @Test
    internal func `REQ-READ-1 a value of the wrong type is damaged, not a crash (R1-9)`()
        async throws
    {
        let entryDamages = [
            "UPDATE pron SET confidence = 'high' WHERE ipa = 'lid'",
            "UPDATE pron SET reviewed = 'yes' WHERE ipa = 'lid'",
            "UPDATE pron SET note = x'FF' WHERE ipa = 'lid'",
            "UPDATE entry SET detail = x'FF' WHERE spelling = 'lead'",
            "UPDATE pron_source SET ref = x'FF' WHERE pron_id = 1",
        ]
        for damage in entryDamages {
            let reader = try DictionaryReader(url: try Self.changed(damage))
            let error = await Self.error { _ = try await reader.entries(forKey: "lead") }
            #expect(error.map(Self.isDamaged) == true, "\(damage)")
        }
        let keys = try DictionaryReader(
            url: try Self.changed("UPDATE search_key SET popularity = 'many' WHERE key = 'lead'"))
        #expect(await Self.error { _ = try await keys.searchKeys() }.map(Self.isDamaged) == true)
        let sources = try DictionaryReader(
            url: try Self.changed("UPDATE source SET rank = 'first' WHERE code = 'cmudict'"))
        #expect(await Self.error { _ = try await sources.sources() }.map(Self.isDamaged) == true)
    }
}
