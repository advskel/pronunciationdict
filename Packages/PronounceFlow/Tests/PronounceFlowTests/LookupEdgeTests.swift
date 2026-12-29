import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the edges of what the lookup builds from a query of several words, and offers above a
/// rare name (REQ-FLOW-3, REQ-FLOW-12, REQ-FLOW-13, D-489, D-497, R8-24).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupEdgeTests {
    /// What the lookup gives for a query.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - entries: The dictionary's entries, as `Self.entry` makes them.
    ///   - popularity: The popularity of a key; any other is 64.
    /// - Returns: The outcome.
    /// - Throws: An error of the stand-in.
    private static func outcome(
        _ query: String, _ entries: [Entry], popularity: [String: Int] = [:]
    ) async throws -> LookupOutcome {
        var byKey: [String: [Entry]] = [:]
        for entry in entries {
            byKey[SpellingKeys.searchKey(entry.spelling), default: []].append(entry)
        }
        let keys = byKey.keys.sorted().map { key in
            SearchKeyRow(
                key: key,
                popularity: popularity[key] ?? 64,
                display: byKey[key]?.first?.spelling ?? key,
                isListed: true)
        }
        let reader = StubReader(byKey, error: nil, keys: keys, fullText: [])
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return try await Lookup(reader: reader, keyList: keyList)
            .outcome(for: query, correcting: true, turnedDown: [])
    }

    /// An entry with one American pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - source: The source of its pronunciation.
    ///   - context: The context.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func entry(
        _ spelling: String, _ kind: EntryKind, from source: String = "cmudict", context: String = ""
    ) throws -> Entry {
        try TestEntries.entry(
            spelling,
            kind,
            [TestEntries.american("ˈkɛɹi", [source])],
            context: context,
            detail: nil)
    }

    /// The words of the stand-in dictionary that "mac book" is made of.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError` for a broken rule.
    private static func macAndBook() throws -> [Entry] {
        [try entry("mac", .word), try entry("book", .word)]
    }

    @Test
    internal func `REQ-FLOW-12 the built name waits where one entry of its letters is no weak one`()
        async throws
    {
        let weak = try Self.entry("Macbook", .name, from: "generated")
        let brand = try Self.entry("MacBook", .brand)
        // Only weak ones: the name built from the words comes first.
        let alone = try await Self.outcome("mac book", Self.macAndBook() + [weak])
        #expect(alone.entries.map(\.spelling) == ["mac book", "Macbook"])
        // One that is no weak one among them: the entries come, and no name is built.
        let both = try await Self.outcome("mac book", Self.macAndBook() + [weak, brand])
        #expect(!both.entries.map(\.spelling).contains("mac book"))
        #expect(Set(both.entries.map(\.spelling)) == ["Macbook", "MacBook"])
    }

    @Test
    internal func `REQ-FLOW-12 a science entry is weak only when its context begins with a number`()
        async throws
    {
        let mineral = try Self.entry("Macbook", .science, context: "mineral")
        let kept = try await Self.outcome("mac book", Self.macAndBook() + [mineral])
        #expect(kept.entries.map(\.spelling) == ["Macbook"])
        let asteroid = try Self.entry("Macbook", .science, context: "5535 Macbook")
        let weak = try await Self.outcome("mac book", Self.macAndBook() + [asteroid])
        #expect(weak.entries.map(\.spelling) == ["mac book", "Macbook"])
    }

    @Test(arguments: [(EntryKind.person, nil), (.place, "New York")] as [(EntryKind, String?)])
    internal func `REQ-FLOW-13 a person without a context is no phrase that a slip meant`(
        kind: EntryKind, corrected: String?
    ) async throws {
        let entries = try [
            Self.entry("new", .word), Self.entry("Yor", .name), Self.entry("york", .word),
            Self.entry("New York", kind),
        ]
        let outcome = try await Self.outcome(
            "new yor", entries, popularity: ["yor": 20, "york": 180])
        #expect(outcome.correction?.shown == corrected)
    }

    @Test
    internal func `REQ-FLOW-3 a word that a source gives keeps the rare name's neighbors back`()
        async throws
    {
        let rare = try Self.entry("Wiliam", .name, from: "generated")
        let popularity = ["wiliam": 101, "william": 190]
        let common = try Self.entry("William", .name)
        let alone = try await Self.outcome("Wiliam", [rare, common], popularity: popularity)
        #expect(alone.didYouMean == ["William"])
        // A sourced word of the same key is no slip.
        let sourced = try Self.entry("wiliam", .word)
        let beside = try await Self.outcome(
            "Wiliam", [rare, sourced, common], popularity: popularity)
        #expect(beside.didYouMean.isEmpty)
    }

    @Test
    internal func `REQ-FLOW-3 a rare name typed in two words offers no common neighbor`()
        async throws
    {
        let rare = try Self.entry("Wiliam", .name, from: "generated")
        let popularity = ["wiliam": 101, "william": 190]
        let common = try Self.entry("William", .name)
        let one = try await Self.outcome("Wiliam", [rare, common], popularity: popularity)
        #expect(one.didYouMean == ["William"])
        let two = try await Self.outcome("Wil iam", [rare, common], popularity: popularity)
        #expect(two.didYouMean.isEmpty)
    }
}
