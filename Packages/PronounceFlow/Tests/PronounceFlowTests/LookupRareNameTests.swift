import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of what is offered above a rare name that may be a slip (REQ-FLOW-3, P-SRCH-13, D-497).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupRareNameTests {
    /// What the lookup offers above the entry of a name typed whole.
    ///
    /// - Parameters:
    ///   - typed: The name.
    ///   - sources: The sources of its pronunciation.
    ///   - keys: The dictionary's keys, in key order.
    /// - Returns: The "Did you mean" words.
    /// - Throws: `EntryError` for a broken rule, or an issue when the name is not found.
    private static func offered(
        _ typed: String, from sources: [String], keys: [SearchKeyRow]
    ) async throws -> [String] {
        let name = try TestEntries.entry(
            typed, .name, [TestEntries.american("ˈwɪljəm", sources)])
        let key = SpellingKeys.searchKey(typed)
        let reader = StubReader([key: [name]], error: nil, keys: keys)
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        let outcome = try await Lookup(reader: reader, keyList: keyList)
            .outcome(for: typed, correcting: true, turnedDown: [])
        // The name typed is always what is shown.
        #expect(outcome.entries == [name])
        #expect(outcome.correction == nil)
        return outcome.didYouMean
    }

    /// A key.
    ///
    /// - Parameters:
    ///   - display: Its display text.
    ///   - popularity: Its popularity.
    ///   - isListed: Whether the key list has it.
    /// - Returns: The row.
    private static func row(_ display: String, _ popularity: Int, isListed: Bool = true)
        -> SearchKeyRow
    {
        SearchKeyRow(
            key: SpellingKeys.searchKey(display),
            popularity: popularity,
            display: display,
            isListed: isListed
        )
    }

    @Test
    internal func `REQ-FLOW-3 a rare name shows the common one above it (wiliam)`() async throws {
        let keys = [Self.row("Wiliam", 101), Self.row("William", 190)]
        #expect(try await Self.offered("Wiliam", from: ["generated"], keys: keys) == ["William"])
        // A name that a source gives is no slip.
        #expect(try await Self.offered("Wiliam", from: ["cmudict"], keys: keys).isEmpty)
        #expect(
            try await Self.offered("Wiliam", from: ["generated", "moby"], keys: keys).isEmpty)
    }

    @Test
    internal func `REQ-FLOW-3 a name that is not in the key list has it too (zainib)`()
        async throws
    {
        let keys = [Self.row("Zainab", 90), Self.row("Zainib", 12, isListed: false)]
        #expect(try await Self.offered("Zainib", from: ["generated"], keys: keys) == ["Zainab"])
    }

    @Test
    internal func `P-SRCH-13 the other word is at least 42 more popular and one edit away`()
        async throws
    {
        let offered = { (popularity: Int, other: String) in
            try await Self.offered(
                "Zainib",
                from: ["generated"],
                keys: [Self.row(other, popularity), Self.row("Zainib", 50)]
            )
        }
        #expect(try await offered(92, "Zainab") == ["Zainab"])
        #expect(try await offered(91, "Zainab").isEmpty)
        // Two edits, though each is a small slip.
        #expect(try await offered(200, "Zainnibb").isEmpty)
    }

    @Test
    internal func `REQ-FLOW-3 every word that could be meant is offered, up to three`()
        async throws
    {
        let keys = [
            Self.row("Karin", 160), Self.row("Karina", 150), Self.row("Karine", 10),
            Self.row("Karinn", 5), Self.row("Marinn", 130), Self.row("Karint", 120),
        ]
        .sorted { $0.key < $1.key }
        let offered = try await Self.offered("Karinn", from: ["generated"], keys: keys)
        #expect(offered.first == "Karin")
        #expect(Set(offered).isSubset(of: ["Karin", "Karina", "Karint", "Marinn"]))
        #expect(offered.count == 3)
    }

    @Test
    internal func `D-488 a Chinese name one letter from another is another name`() async throws {
        let keys = [Self.row("Zhenyi", 20), Self.row("Zhenyu", 120)]
        #expect(try await Self.offered("Zhenyi", from: ["generated"], keys: keys).isEmpty)
    }

    @Test(arguments: [
        ("siences", false, false), ("sienced", false, false), ("Sience's", false, true),
        ("siences", true, true),
    ])
    internal func `REQ-WF-1 D-504 a rare name has a possessive and no other form`(
        typed: String, isListed: Bool, isBuilt: Bool
    ) async throws {
        let name = try TestEntries.entry(
            "Sience", .name, [TestEntries.american("ˈsaɪəns", ["generated"])])
        // No key near the query, so that nothing is corrected.
        let keys = [Self.row("Sience", 1, isListed: isListed), Self.row("Zebra", 100)]
        let reader = StubReader(["sience": [name]], error: nil, keys: keys)
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        let outcome = try await Lookup(reader: reader, keyList: keyList)
            .outcome(for: typed, correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.spelling) == (isBuilt ? [typed] : []))
    }

    @Test
    internal func `REQ-WF-1 D-504 a word from a source has its forms beside a rare name`()
        async throws
    {
        let name = try TestEntries.entry(
            "Zorb", .name, [TestEntries.american("zɔɹp", ["generated"])])
        let word = try TestEntries.entry(
            "zorb", .word, [TestEntries.american("zɔɹb", ["wiktionary"])])
        let reader = StubReader(
            ["zorb": [name, word]], error: nil, keys: [Self.row("zorb", 1, isListed: false)])
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        let outcome = try await Lookup(reader: reader, keyList: keyList)
            .outcome(for: "zorbs", correcting: true, turnedDown: [])
        #expect(outcome.entries.first?.pronunciations.map(\.ipa) == ["zɔɹbz"])
    }
}
