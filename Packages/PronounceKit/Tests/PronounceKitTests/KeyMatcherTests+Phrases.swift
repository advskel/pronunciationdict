import Testing

@testable import PronounceKit

/// Tests of a word typed for another in a phrase (REQ-FLOW-13, P-SRCH-12, D-489, D-510).
extension KeyMatcherTests {
    /// How much more popular a phrase's word is than the typed one, when the query slips in it.
    ///
    /// - Parameters:
    ///   - typed: The query's words.
    ///   - phrase: The phrase's.
    ///   - keys: The keys and their popularity.
    /// - Returns: The gain, or nil when the query is no slip in the phrase.
    /// - Throws: `SearchKeyListError` for an empty key.
    private static func gain(
        _ typed: [String], _ phrase: [String], _ keys: [String: Int]
    ) throws -> Int? {
        KeyMatcher(list: try list(keys)).phraseSlipGain(of: typed, to: phrase)
    }

    @Test(
        arguments: [(1, 254), (60, 195), (79, 176), (80, nil), (81, nil), (200, nil)]
            as [(Int, Int?)])
    internal func `D-510 a typed word of popularity 80 is no slip, one of 79 is`(
        known: Int, gain: Int?
    ) throws {
        #expect(KitConstants.commonPhraseWord == 80)
        let keys = ["dry": 150, "fine": known, "wine": 255]
        #expect(try Self.gain(["dry", "fine"], ["dry", "wine"], keys) == gain)
    }

    @Test
    internal func `D-510 a word the list does not have is as rare as the rarest`() throws {
        // The typed word: the least popularity, 1.
        #expect(
            try Self.gain(["dry", "fine"], ["dry", "wine"], ["dry": 150, "wine": 255]) == 254)
        // The phrase's: the same, so it gains nothing.
        #expect(try Self.gain(["dry", "wine"], ["dry", "fine"], ["dry": 150, "wine": 5]) == nil)
        #expect(try Self.gain(["dry", "fine"], ["dry", "wine"], ["dry": 150]) == nil)
    }

    @Test(arguments: [(81, 21), (80, 20), (79, nil), (61, nil), (60, nil)] as [(Int, Int?)])
    internal func `P-SRCH-12 the right word is at least 20 more popular than the typed one`(
        right: Int, gain: Int?
    ) throws {
        #expect(KitConstants.phraseSlipMargin == 20)
        // The typed word is 60.
        let keys = ["ice": 150, "cram": 60, "cream": right]
        #expect(try Self.gain(["ice", "cram"], ["ice", "cream"], keys) == gain)
    }

    @Test(
        arguments: [
            // A letter changed, one missing, one more, and two neighbors swapped.
            (["ice", "crean"], ["ice", "cream"]), (["ice", "crem"], ["ice", "cream"]),
            (["ice", "creaam"], ["ice", "cream"]), (["ice", "craem"], ["ice", "cream"]),
            (["ice", "xream"], ["ice", "cream"]),
            // One typed two places from where it belongs, to either side, at each place (D-524).
            (["ice", "recam"], ["ice", "cream"]), (["ice", "ecram"], ["ice", "cream"]),
            (["ice", "cearm"], ["ice", "cream"]), (["ice", "crmea"], ["ice", "cream"]),
            // The word may be any of them.
            (["crean", "ice"], ["cream", "ice"]), (["a", "crean", "b"], ["a", "cream", "b"]),
        ] as [([String], [String])])
    internal func `P-SRCH-12 a word one edit from the phrase's is a slip in it`(
        typed: [String], phrase: [String]
    ) throws {
        let keys = [
            "ice": 150, "cream": 200, "crean": 3, "crem": 3, "creaam": 3, "craem": 3, "xream": 3,
            "recam": 3, "ecram": 3, "cearm": 3, "crmea": 3,
            "a": 99, "b": 99,
        ]
        #expect(try Self.gain(typed, phrase, keys) == 197)
    }

    @Test(
        arguments: [
            // Two edits, and nothing in common.
            (["ice", "crxan"], ["ice", "cream"]), (["ice", "reamc"], ["ice", "cream"]),
            (["ice", "cat"], ["ice", "cream"]),
            // Two words changed, a word more, one word, and none.
            (["ace", "crean"], ["ice", "cream"]), (["ice", "crean", "x"], ["ice", "cream"]),
            (["crean"], ["cream"]), ([], []),
            // The phrase itself.
            (["ice", "cream"], ["ice", "cream"]),
        ] as [([String], [String])])
    internal func `P-SRCH-12 a query that is not one word's slip is no slip in the phrase`(
        typed: [String], phrase: [String]
    ) throws {
        let keys = ["ice": 150, "cream": 200, "crean": 3, "crxan": 3, "cat": 3, "ace": 3, "x": 3]
        #expect(try Self.gain(typed, phrase, keys) == nil)
    }

    @Test(arguments: [("bat", "cat"), ("bet", "bit"), ("sat", "set")])
    internal func `P-SRCH-12 a right word of 3 letters is slipped to`(
        typed: String, right: String
    ) throws {
        #expect(KitConstants.shortestSlippedWord == 3)
        let keys = ["so": 150, typed: 3, right: 200]
        #expect(try Self.gain(["so", typed], ["so", right], keys) == 197)
    }

    @Test(arguments: [("at", "it"), ("be", "he"), ("on", "in")])
    internal func `P-SRCH-12 a right word of 2 letters is no slip`(
        typed: String, right: String
    ) throws {
        let keys = ["so": 150, typed: 3, right: 200]
        #expect(try Self.gain(["so", typed], ["so", right], keys) == nil)
    }

    @Test(arguments: [("yo", "york"), ("ne", "newark"), ("ne", "new")])
    internal func `P-SRCH-12 of a last word cut short 2 letters or more were typed`(
        typed: String, right: String
    ) throws {
        #expect(KitConstants.shortestCutWord == 2)
        let keys = ["in": 150, typed: 3, right: 200]
        #expect(try Self.gain(["in", typed], ["in", right], keys) == 197)
    }

    @Test(arguments: [("n", "newark"), ("y", "york"), ("n", "new")])
    internal func `P-SRCH-12 of a last word cut short 1 letter is no slip`(
        typed: String, right: String
    ) throws {
        let keys = ["in": 150, typed: 3, right: 200]
        #expect(try Self.gain(["in", typed], ["in", right], keys) == nil)
    }

    @Test
    internal func `P-SRCH-12 only the last word may be cut short`() throws {
        let keys = ["yo": 3, "york": 200, "city": 150]
        #expect(try Self.gain(["yo", "city"], ["york", "city"], keys) == nil)
        #expect(try Self.gain(["city", "yo"], ["city", "york"], keys) == 197)
    }

    @Test(
        arguments: [
            (["mark", "ii"], ["mark", "vii"]), (["phase", "iv"], ["phase", "ivy"]),
            (["part", "xi"], ["part", "xii"]), (["chapter", "vi"], ["chapter", "vii"]),
            (["mark", "ii"], ["mark", "iii"]),
        ] as [([String], [String])])
    internal func `REQ-FLOW-13 D-510 a numeral typed is no slip in a phrase`(
        typed: [String], phrase: [String]
    ) throws {
        // The right word is far more popular and one edit from the numeral: "mark ii" is not
        // *Mark VII*.
        let keys = [
            "mark": 150, "phase": 150, "part": 150, "chapter": 150, "ii": 5, "vii": 200, "iv": 5,
            "ivy": 200, "xi": 5, "xii": 200, "vi": 5, "iii": 200,
        ]
        #expect(try Self.gain(typed, phrase, keys) == nil)
    }

    @Test
    internal func `REQ-FLOW-13 D-510 the same slip of a word that is no numeral is a slip`() throws
    {
        let keys = ["mark": 150, "aa": 5, "aaa": 200, "ii": 5, "iii": 200]
        #expect(try Self.gain(["mark", "aa"], ["mark", "aaa"], keys) == 195)
        #expect(try Self.gain(["mark", "ii"], ["mark", "iii"], keys) == nil)
    }

    @Test
    internal func `P-SRCH-13 a letter two places off is a slip for the hint too (D-524)`() throws {
        let matcher = KeyMatcher(
            list: try Self.list(["adolfo": 120, "aldo": 130, "alfonso": 130, "adolf": 125]))
        #expect(matcher.commonNeighbors(of: "Aldofo", popularity: 20).map(\.text) == ["adolfo"])
        #expect(matcher.commonNeighbors(of: "Aldofo", popularity: 79).isEmpty)
        // Two slips are none.
        #expect(matcher.commonNeighbors(of: "Aldofu", popularity: 20).isEmpty)
    }
}
