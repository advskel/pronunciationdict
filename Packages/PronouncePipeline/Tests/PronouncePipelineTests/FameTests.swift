import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of how well known a person is, and of what that does to the search (REQ-IDX-2 to -5,
/// P-SRCH-7, D-525).
internal struct FameTests {
    /// A dictionary of people whom only the AI says, with a number of Wikipedias each, and other
    /// records.
    ///
    /// - Parameters:
    ///   - people: The people, by name.
    ///   - others: The other records.
    /// - Returns: The merge's result.
    /// - Throws: An error for a record that breaks a rule.
    private static func merged(_ people: [String: Int], others: [SourcedRecord] = []) throws
        -> MergeResult
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: ["einstein": 9_000])
        merger.evidence.knownPeople = Set(
            people.keys.map { ExactText(SpellingKeys.mergeKey($0)) })
        merger.fame = Fame(
            articles: Dictionary(
                uniqueKeysWithValues: people.map { (SpellingKeys.searchKey($0.key), $0.value) }))
        let records = try people.keys.sorted()
            .map { name in
                try MergeFixture.specific(
                    "generated", name, .person, ["ˈkɑɹl ˈmɑɹks"], context: name)
            }
        return try merger.merge(records + others)
    }

    /// The row of a search key.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - result: The merge's result.
    /// - Returns: The row.
    /// - Throws: An issue when there is none.
    private static func row(_ key: String, in result: MergeResult) throws -> SearchKeyRow {
        try #require(result.searchKeys.first { $0.key == key })
    }

    @Test(arguments: [
        (0, 64), (9, 64), (10, 64), (11, 65), (50, 85), (100, 94), (315, 109), (336, 109),
        (5_000, 109),
    ])
    internal func `P-SRCH-7 a person's popularity goes by the Wikipedias, never to 110`(
        articles: Int, figure: Int
    ) {
        #expect(Fame.figure(articles: articles) == figure)
    }

    @Test
    internal func `REQ-IDX-2 REQ-IDX-5 a person's whole name is as popular as known, and listed`()
        throws
    {
        let guide = try MergeFixture.specific(
            "voa", "Einstein", .person, ["ˈaɪnstaɪn"], context: "Albert Einstein")
        let result = try Self.merged(
            ["Karl Marx": 100, "Mary Rivers": 10, "Albert Einstein": 300], others: [guide])
        #expect(try Self.row("karlmarx", in: result).popularity == 94)
        #expect(try Self.row("maryrivers", in: result).popularity == 64)
        // The surname that a guide says of him alone keeps its own, his whole name does not.
        #expect(try Self.row("einstein", in: result).popularity == 64)
        #expect(try Self.row("alberteinstein", in: result).popularity == 108)
        #expect(!result.searchKeys.contains { !$0.isListed })
    }

    @Test
    internal func `REQ-IDX-4 a person's text beats a name that only the AI gives (D-525)`() throws {
        let rare = try MergeFixture.name("generated", "Karlmarx", ["ˈkɑɹlmɑɹks"])
        let sourced = try MergeFixture.name("wiktionary", "Maryrivers", ["ˈmɛɹiˌɹɪvɚz"])
        let result = try Self.merged(
            ["Karl Marx": 336, "Mary Rivers": 20], others: [rare, sourced])
        let row = try Self.row("karlmarx", in: result)
        #expect(row.display == "Karl Marx")
        #expect(row.popularity == 109)
        // The name stays an entry of its own, and one that a source gives is weighed as before.
        #expect(MergeFixture.entry(result, "Karlmarx", .name) != nil)
        #expect(try Self.row("maryrivers", in: result).display == "Maryrivers")
    }

    @Test
    internal func `REQ-IDX-4 a name better known than the person keeps its text (D-531)`() throws {
        let names = NameLists(
            surnames: MergeFixture.ranked(["AA", "BB", "CC", "ARACELI", "ZOELEE"]), givenNames: [])
        var merger = Merger(names: names, wordRanks: [:])
        // The surname of rank 4 has 230, and its key's two people 64 and 94.
        merger.fame = Fame(articles: ["araceli": 100, "zoelee": 10])
        let result = try merger.merge([
            MergeFixture.name("generated", "Araceli", ["ˌɑɹəˈsɛli"]),
            MergeFixture.name("generated", "Zoelee", ["ˌzoʊiˈli"]),
            MergeFixture.specific(
                "generated", "Ara Celi", .person, ["ˌɑɹə ˈsɛli"], context: "Ara Celi"),
            MergeFixture.specific(
                "generated", "Zoe Lee", .person, ["ˌzoʊi ˈli"], context: "Zoe Lee"),
        ])
        #expect(try Self.row("araceli", in: result).display == "Araceli")
        #expect(try Self.row("zoelee", in: result).display == "Zoelee")
    }

    @Test(arguments: [
        // A person (P) and a name (N) with their figures, in both orders; then a name between
        // two people, and two names.
        ("P94 N1", "undecided kept"), ("N1 P94", "undecided taken"),
        ("P64 N98", "undecided taken"), ("N98 P64", "undecided kept"),
        ("N64 P64", "undecided taken"), ("P64 N80 P94 P70", "undecided taken taken undecided"),
        ("P64 N80 N90", "undecided taken undecided"),
    ])
    internal func `REQ-IDX-4 of a person and a name of the AI's the better known is shown (D-531)`(
        entries: String, verdicts: String
    ) throws {
        let person = try MergeFixture.specific(
            "generated", "Ara Celi", .person, ["ˌɑɹə ˈsɛli"], context: "Ara Celi")
        let name = try MergeFixture.name("generated", "Araceli", ["ˌɑɹəˈsɛli"])
        let made = try Merger(names: MergeFixture.names, wordRanks: [:]).merge([person, name])
        let one = try #require(MergeFixture.entry(made, "Ara Celi", .person))
        let other = try #require(MergeFixture.entry(made, "Araceli", .name))
        var rivals = DisplayRivals()
        let found = try entries.split(separator: " ").map { entry in
            let figure = try #require(Int(entry.dropFirst()))
            return "\(rivals.weigh(entry.first == "P" ? one : other, figure: figure))"
        }
        #expect(found.joined(separator: " ") == verdicts)
    }

    @Test
    internal func `REQ-IDX-3 people whom only the AI says come last, the best known first (D-525)`()
        throws
    {
        let sourced = try MergeFixture.specific(
            "voa", "Zeno Koch", .person, ["ˈzinoʊ ˈkoʊk"], context: "Zeno Koch")
        let result = try Self.merged(
            ["Abe Jordan": 11, "Karl Marx": 100, "Mary Rivers": 50, "Ann Koch": 50],
            others: [sourced])
        let people = result.entries.filter { $0.entry.kind == .person }.map(\.entry.spelling)
        #expect(people == ["Zeno Koch", "Karl Marx", "Ann Koch", "Mary Rivers", "Abe Jordan"])
    }
}
