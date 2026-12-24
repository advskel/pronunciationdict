import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests that what is general comes before its examples on a card (REQ-IDX-3, D-452).
internal struct GeneralFirstTests {
    /// One meaning of a spelling.
    private struct Meaning {
        /// Its kind.
        let kind: EntryKind

        /// Its context; empty for a plain one.
        let context: String

        /// Its first sound.
        let ipa: String

        /// Makes a meaning.
        ///
        /// - Parameters:
        ///   - kind: Its kind.
        ///   - context: Its context.
        ///   - ipa: Its first sound.
        init(_ kind: EntryKind, _ context: String, _ ipa: String) {
            self.kind = kind
            self.context = context
            self.ipa = ipa
        }
    }

    /// The entries of a spelling in order, each as its kind and its context.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - entries: The meanings, in the order before.
    /// - Returns: The lines, such as "person Muhammad Ali".
    /// - Throws: `EntryError`.
    private static func order(
        _ spelling: String, _ entries: [Meaning]
    ) throws -> [String] {
        var made = try entries.map { entry in
            try SpellingReviewFixture.entry(
                spelling,
                entry.kind,
                [(entry.ipa, ["wikipedia"])],
                context: entry.context,
                detail: nil)
        }
        GeneralFirst.apply(to: &made)
        return made.map { $0.context.isEmpty ? $0.kind.code : "\($0.kind.code) \($0.context)" }
    }

    @Test
    internal func `D-452 the plain name comes before the people and the characters who have it`()
        throws
    {
        let ali = try Self.order(
            "Ali",
            [
                Meaning(.person, "Muhammad Ali", "ɑˈli"), Meaning(.person, "Ali Serim", "ɑˈli"),
                Meaning(.name, "", "ɑˈli"),
            ])
        #expect(ali == ["name", "person Muhammad Ali", "person Ali Serim"])
        let holmes = try Self.order(
            "Holmes", [Meaning(.fiction, "Sherlock Holmes", "hoʊmz"), Meaning(.name, "", "hoʊmz")])
        #expect(holmes == ["name", "fiction Sherlock Holmes"])
        // It was so already.
        let hewitt = try Self.order(
            "Hewitt",
            [Meaning(.name, "", "ˈhjuɪt"), Meaning(.person, "Jennifer Love Hewitt", "ˈhjuɪt")])
        #expect(hewitt == ["name", "person Jennifer Love Hewitt"])
    }

    @Test
    internal func `D-452 a place or a brand that comes first still does`() throws {
        let quincy = try Self.order(
            "Quincy",
            [
                Meaning(.place, "Quincy, Massachusetts", "ˈkwɪnzi"),
                Meaning(.person, "John Quincy Adams", "ˈkwɪnzi"), Meaning(.name, "", "ˈkwɪnzi"),
            ])
        #expect(quincy == ["place Quincy, Massachusetts", "name", "person John Quincy Adams"])
        let weber = try Self.order(
            "Weber",
            [
                Meaning(.brand, "", "ˈwɛbɚ"), Meaning(.name, "", "ˈwɛbɚ"),
                Meaning(.person, "Dick Weber", "ˈwɛbɚ"),
            ])
        #expect(weber == ["brand", "name", "person Dick Weber"])
    }

    @Test
    internal func `D-448 a person who says the name otherwise keeps the first card`() throws {
        let swayze = try Self.order(
            "Swayze", [Meaning(.person, "Patrick Swayze", "ˈsweɪzi"), Meaning(.name, "", "sweɪz")])
        #expect(swayze == ["person Patrick Swayze", "name"])
        // Of two cards, each has its own order, and their places stay.
        let koch = try Self.order(
            "Koch",
            [
                Meaning(.person, "Ed Koch", "kɑtʃ"), Meaning(.person, "Robert Koch", "kɔk"),
                Meaning(.name, "", "kɑtʃ"),
                Meaning(.word, "", "kɔk"),
            ])
        #expect(koch == ["name", "word", "person Ed Koch", "person Robert Koch"])
    }

    @Test
    internal func `D-464 two first sounds that are respelled alike share a card`() throws {
        // Both are muh-RAN.
        let moran = try Self.order(
            "Moran", [Meaning(.person, "Jason Moran", "məˈɹæn"), Meaning(.name, "", "mʌˈɹæn")])
        #expect(moran == ["name", "person Jason Moran"])
    }

    @Test
    internal func `D-452 a word with a context is no plain one`() throws {
        let april = try Self.order(
            "April",
            [Meaning(.person, "April Ryan", "ˈeɪpɹəl"), Meaning(.word, "Easter", "ˈeɪpɹəl")])
        #expect(april == ["person April Ryan", "word Easter"])
    }

    @Test
    internal func `D-452 an entry without an American sound shares no card`() throws {
        // Each has only its original-language pronunciation, so no card shows either.
        let german = try #require(LanguageTag("de"))
        var entries = try [(EntryKind.person, "Robert Koch"), (.name, "")].map { kind, context in
            try Entry(
                spelling: "Koch",
                kind: kind,
                pronunciations: [
                    try Pronunciation(
                        ipa: "kɔx",
                        language: german,
                        label: .original,
                        sources: [SourceCode(rawValue: "wikipedia")],
                        confidence: 1)
                ],
                context: context
            )
        }
        GeneralFirst.apply(to: &entries)
        #expect(entries.map(\.kind) == [.person, .name])
    }
}
