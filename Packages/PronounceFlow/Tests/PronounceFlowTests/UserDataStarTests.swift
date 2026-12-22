import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of what a star follows: the spelling and the sound (REQ-USR-2, REQ-UI-14, D-397).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct UserDataStarTests {
    /// Data on a file, started with the tests' sources.
    ///
    /// - Parameter url: The file.
    /// - Returns: The data.
    private static func data(at url: URL) async -> UserData {
        let data = UserData { UserStore.open(url: url) }
        await data.start(sources: TestEntries.sources)
        return data
    }

    /// The word *bass*, said both ways, and one entry of each sound.
    ///
    /// - Returns: The entries, in `sort` order.
    /// - Throws: `EntryError` if one breaks a rule.
    private static func bass() throws -> [Entry] {
        try [
            TestEntries.said("bass", .word, ["bæs", "beɪs"]),
            TestEntries.said("Bass", .person, ["bæs"], "Lance Bass"),
            TestEntries.said("Bass", .topic, ["beɪs"], "Bass (sound)"),
        ]
    }

    @Test
    internal func `REQ-USR-2 a favorite's copy makes the same card again`() async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let entries = try [
            TestEntries.entry(
                "Rose",
                .name,
                [
                    TestEntries.american("ˈɹoʊzɪz", ["cmudict"]),
                    TestEntries.american("ˈɹɔzɪz", ["cmudict"], label: .also, note: "old"),
                    TestEntries.original("ˈʁoz", "fr", note: nil),
                ]
            ),
            Entry(
                spelling: "Rose",
                kind: .place,
                pronunciations: [
                    TestEntries.american("ˈɹoʊzəz", ["misaki_gold"], label: .local, note: nil)
                ],
                context: "Rose",
                detail: "Town",
                isDetailFromAI: true
            ),
        ]
        for card in try TestEntries.cards(entries) + TestEntries.cards(Self.bass()) {
            await Self.data(at: url).toggleFavorite(card)
            // A new launch reads it back.
            let favorite = try #require(await Self.data(at: url).favorites.first)
            let again = try #require(favorite.card)
            #expect(again.spelling == card.spelling)
            #expect(again.names == card.names)
            #expect(again.pronunciations == card.pronunciations)
            #expect(again.entries == card.entries)
        }
        #expect(await Self.data(at: url).favorites.count == 3)
    }

    @Test
    internal func `D-397 each sound of a word has a star of its own, whose row is not the other's`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let data = await Self.data(at: url)
        let cards = TestEntries.cards(try Self.bass(), typed: "bass")
        await data.toggleFavorite(cards[0])
        #expect(cards.map(data.isFavorite) == [true, false])
        // The word is the first entry of both cards, and the table has one row for it.
        await data.toggleFavorite(cards[1])
        #expect(cards.map(data.isFavorite) == [true, true])
        #expect(data.favorites.map(\.key.kind) == [.topic, .word])
        #expect(data.favorites.map(\.spelling) == ["bass", "bass"])
        await data.toggleFavorite(cards[0])
        #expect(cards.map(data.isFavorite) == [false, true])
    }

    @Test
    internal func `D-397 a star stays on when the kind changes and a meaning is added`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let data = await Self.data(at: url)
        let old = try TestEntries.said("Pikachu", .topic, ["ˈpikətʃu"], "Pikachu")
        await data.toggleFavorite(try #require(TestEntries.cards([old]).first))
        let new = try [
            TestEntries.said("PIKACHU", .brand, ["ˈpikəˌtʃu"]),
            TestEntries.said("Pikachu", .fiction, ["ˈpikətʃu"], "Pokémon"),
        ]
        let card = try #require(TestEntries.cards(new).first)
        #expect(data.isFavorite(card))
        // Another sound, or another spelling, is no favorite.
        let other = try TestEntries.said("Pikachu", .fiction, ["ˈpaɪkətʃu"], "Pokémon")
        #expect(!data.isFavorite(try #require(TestEntries.cards([other]).first)))
        let spelled = try TestEntries.said("Pikachoo", .fiction, ["ˈpikətʃu"], "Pokémon")
        #expect(!data.isFavorite(try #require(TestEntries.cards([spelled]).first)))
    }

    @Test
    internal func `D-397 removing the star removes every favorite of the spelling and sound`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        // An earlier version kept one row for each entry.
        let store = try GuessScreen.store(at: url)
        let entries = try [
            TestEntries.said("Lima", .name, ["ˈlaɪmə"]),
            TestEntries.said("Lima", .place, ["ˈlaɪmə"], "Lima, Ohio"),
            TestEntries.said("Lima", .place, ["ˈlimə"], "Lima, Peru"),
        ]
        for entry in entries {
            try await store.addFavorite(
                spelling: entry.spelling,
                kind: entry.kind,
                context: entry.context,
                entries: EntryCopy.text(of: [entry]),
                at: Date(timeIntervalSince1970: 0)
            )
        }
        let data = await Self.data(at: url)
        #expect(data.favorites.count == 3)
        let cards = TestEntries.cards(entries)
        #expect(cards.map(data.isFavorite) == [true, true])
        await data.toggleFavorite(try #require(cards.first))
        #expect(data.favorites.map(\.key.context) == ["Lima, Peru"])
        #expect(cards.map(data.isFavorite) == [false, true])
    }

    @Test
    internal func `REQ-USR-2 a favorite whose copy cannot be read is matched by its row`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        try await GuessScreen.store(at: url).addFavorite(
            spelling: "Peabody",
            kind: .place,
            context: "Peabody, Massachusetts",
            entries: "not a copy",
            at: Date(timeIntervalSince1970: 0)
        )
        let data = await Self.data(at: url)
        let town = try TestEntries.said(
            "Peabody", .place, ["ˈpibədi"], "Peabody, Massachusetts")
        let card = try #require(TestEntries.cards([town]).first)
        #expect(data.isFavorite(card))
        #expect(data.favorites.map(\.spelling) == ["Peabody"])
        let name = try TestEntries.said("Peabody", .name, ["ˈpibədi"])
        #expect(!data.isFavorite(try #require(TestEntries.cards([name]).first)))
        await data.toggleFavorite(card)
        #expect(data.favorites.isEmpty)
    }
}
