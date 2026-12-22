import Foundation
import GRDB
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of migration "2", which gives a favorite's row the sound of its card (`04` §5, REQ-USR-2,
/// D-419).
@Suite(.temporaryFolder)
internal struct UserStoreMigrationTests {
    /// The word *lead* with some pronunciations, as a favorite's copy.
    ///
    /// - Parameter ipas: Each pronunciation's language and IPA.
    /// - Returns: The copy.
    /// - Throws: `EntryError` if it breaks a rule.
    private static func copy(_ ipas: [(language: LanguageTag, ipa: String)]) throws -> String {
        let pronunciations = try ipas.map { language, ipa in
            try Pronunciation(
                ipa: ipa,
                language: language,
                label: language.isAmericanEnglish ? .common : .original,
                sources: [.wikipedia],
                confidence: 1
            )
        }
        return EntryCopy.text(of: [
            try Entry(spelling: "lead", kind: .word, pronunciations: pronunciations)
        ])
    }

    /// Makes the test's file with migration "1" only, and favorites as that version wrote them.
    ///
    /// - Parameter copies: Each favorite's context and copy, the oldest first.
    /// - Throws: An error when the file cannot be written.
    private static func makeFirstVersion(_ copies: [(context: String, copy: String)]) throws {
        try FileManager.default.createDirectory(
            at: UserStoreTests.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let queue = try DatabaseQueue(path: UserStoreTests.url.path)
        try UserStore.migrator.migrate(queue, upTo: StoreConstants.firstUserMigration)
        try queue.write { database in
            for (index, row) in copies.enumerated() {
                try database.execute(
                    sql: """
                        INSERT INTO favorite (id, spelling, kind, context, entries, added_at)
                        VALUES (?, 'lead', 'word', ?, ?, ?)
                        """,
                    arguments: [index + 5, row.context, row.copy, "2026-12-18T14:03:2\(index)Z"])
            }
            try database.execute(sql: "INSERT INTO recent VALUES ('koch', 'Koch', 'now')")
        }
        try queue.close()
    }

    @Test
    internal func `REQ-USR-2 migration 2 fills each favorite's sound from its copy (D-419)`()
        async throws
    {
        let german = try #require(LanguageTag("de"))
        let readable = try Self.copy([(german, "leːt"), (.americanEnglish, "lɛd")])
        try Self.makeFirstVersion([
            ("", readable), ("damaged", "not a copy"),
            ("foreign", try Self.copy([(german, "leːt")])),
        ])
        let store = try UserStoreTests.store()
        let favorites = try await store.favorites()
        // Every row is kept, with its copy and its place.
        #expect(favorites.map(\.context) == ["foreign", "damaged", ""])
        #expect(favorites.map(\.sound) == ["", "", "lɛd"])
        #expect(favorites.last?.entries == readable)
        #expect(favorites.last?.addedAt == "2026-12-18T14:03:20Z")
        #expect(try await store.recentSearches().map(\.query) == ["Koch"])
        let ids = try await DatabaseQueue(path: UserStoreTests.url.path).read { database in
            try Int.fetchAll(database, sql: "SELECT id FROM favorite ORDER BY id")
        }
        #expect(ids == [5, 6, 7])
    }

    @Test
    internal func `REQ-USR-2 two sounds of one entry have a row each after migration 2`()
        async throws
    {
        try Self.makeFirstVersion([("", try Self.copy([(.americanEnglish, "lɛd")]))])
        let store = try UserStoreTests.store()
        for (sound, entries) in [("lid", "[1]"), ("lɛd", "[2]"), ("lid", "[3]")] {
            try await store.addFavorite(
                NewFavorite(
                    spelling: "lead",
                    kind: .word,
                    context: "",
                    sound: sound,
                    entries: entries,
                    date: UserStoreTests.start
                ))
        }
        #expect(try await store.favorites().map(\.entries) == ["[3]", "[2]"])
        try await store.removeFavorite(spelling: "lead", kind: .word, context: "", sound: "lɛd")
        #expect(try await store.favorites().map(\.sound) == ["lid"])
    }
}
