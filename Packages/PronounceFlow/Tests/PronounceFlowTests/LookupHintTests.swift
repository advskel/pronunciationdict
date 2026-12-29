import Testing

@testable import PronounceFlow

/// Tests of "Did you mean" above a form that step 3 built, and above a name typed with its
/// accents (REQ-FLOW-3, P-SRCH-13, D-497, D-513, D-521).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupHintTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The entries: *Jae* has a plural, *James* is far more common and one letter from it, and
    /// *jabs* is a little more so, and *Jabłońska* is a name only the AI answers give.
    private static let items = [
        Item(.name, "Jae", "dʒeɪ"), Item(.name, "James", "dʒeɪmz"), Item(.word, "jabs", "dʒæbz"),
        Item(.name, "Jabłońska", "jəˈblɑnskə", by: ["generated"]),
        Item(.name, "Jablonski", "jəˈblɑnski"), Item(.word, "box", "bɑks"),
        Item(.word, "boxer", "ˈbɑksɚ"),
    ]

    /// How popular the keys are; any other is 64.
    private static let usual = [
        "jae": 50, "james": 200, "jabs": 60, "jablonska": 5, "jablonski": 200, "box": 120,
        "boxer": 255,
    ]

    /// The stand-in dictionary.
    ///
    /// - Parameter more: Popularity that takes the place of the usual's.
    /// - Returns: The dictionary.
    private static func dictionary(_ more: [String: Int] = [:]) -> StandInDictionary {
        StandInDictionary(items, popularity: usual.merging(more) { $1 })
    }

    @Test(arguments: ["jaes", "Jaes", "JAES", "jaes?"])
    internal func `REQ-FLOW-3 D-513 a form that step 3 built has a much more common word above`(
        query: String
    ) async throws {
        let outcome = try await Self.dictionary().outcome(query)
        #expect(outcome.entries.count == 1)
        #expect(outcome.entries.first?.pronunciations.first?.ipa == "dʒeɪz")
        #expect(outcome.didYouMean == ["James"])
        #expect(outcome.correction == nil)
    }

    @Test(
        arguments: [(91, []), (92, ["James"]), (93, ["James"]), (255, ["James"])]
            as [(Int, [String])])
    internal func `P-SRCH-13 D-513 the word is offered when it is 42 more popular than the base`(
        popularity: Int, meant: [String]
    ) async throws {
        // *Jae* is 50, and *jabs* at 60 is never so much more.
        let outcome = try await Self.dictionary(["james": popularity]).outcome("jaes")
        #expect(outcome.didYouMean == meant)
        #expect(outcome.entries.first?.pronunciations.first?.ipa == "dʒeɪz")
    }

    @Test(arguments: [(161, []), (162, ["boxer"]), (255, ["boxer"])] as [(Int, [String])])
    internal func `P-SRCH-13 D-513 the most popular of the bases is the one it is measured by`(
        popularity: Int, meant: [String]
    ) async throws {
        // *boxes* is *box*'s plural, at 120; *boxe* is no entry.
        let outcome = try await Self.dictionary(["boxer": popularity]).outcome("boxes")
        #expect(outcome.entries.map(\.spelling) == ["boxes"])
        #expect(outcome.entries.first?.detail == "from box")
        #expect(outcome.didYouMean == meant)
    }

    @Test(arguments: ["jae's", "Jae's", "jae\u{2019}s", "jae's?"])
    internal func `REQ-FLOW-3 D-513 a typed possessive is no slip and has no hint`(
        query: String
    ) async throws {
        let outcome = try await Self.dictionary().outcome(query)
        #expect(outcome.entries.first?.pronunciations.first?.ipa == "dʒeɪz")
        #expect(outcome.didYouMean.isEmpty)
    }

    @Test
    internal func `REQ-FLOW-6 D-513 a word turned down is not offered again, search instead is`()
        async throws
    {
        let down = try await Self.dictionary().outcome("jaes", turnedDown: ["James"])
        #expect(down.didYouMean.isEmpty)
        #expect(down.entries.first?.pronunciations.first?.ipa == "dʒeɪz")
        let other = try await Self.dictionary().outcome("jaes", turnedDown: ["Jabs"])
        #expect(other.didYouMean == ["James"])
        let instead = try await Self.dictionary().outcome("jaes", correcting: false)
        #expect(instead.didYouMean == ["James"])
        #expect(instead.entries.first?.pronunciations.first?.ipa == "dʒeɪz")
    }

    @Test(
        arguments: [
            // Typed with its accents a name is no slip, and without them it may be.
            ("Jabłońska", []), ("jabłońska", []), ("Jablonska", ["Jablonski"]),
            ("jablonska", ["Jablonski"]),
        ] as [(String, [String])])
    internal func `REQ-FLOW-3 D-521 a name typed with its accents has no hint above it`(
        query: String, meant: [String]
    ) async throws {
        let outcome = try await Self.dictionary().outcome(query)
        #expect(outcome.entries.map(\.spelling) == ["Jabłońska"])
        #expect(outcome.didYouMean == meant)
    }
}
