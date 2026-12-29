import Testing

@testable import PronounceKit

/// Tests of the four limits of a slip in a phrase of known words, each at, below, and above
/// (REQ-FLOW-13, P-SRCH-12, D-489, R8-24).
internal struct KeyMatcherEdgeTests {
    /// A matcher over some keys, each its own display text.
    ///
    /// - Parameter keys: The keys and their popularity.
    /// - Returns: The matcher.
    /// - Throws: `SearchKeyListError` for an empty or repeated key.
    private static func matcher(_ keys: [String: Int]) throws -> KeyMatcher {
        var list = SearchKeyList()
        for key in keys.keys.sorted(by: { Array($0.utf8).lexicographicallyPrecedes($1.utf8) }) {
            try list.append(key: key, popularity: keys[key] ?? 1, display: key)
        }
        return KeyMatcher(list: list)
    }

    /// How much more popular the phrase's own word is, when the query is a slip in it.
    ///
    /// - Parameters:
    ///   - typed: The query's words.
    ///   - phrase: The phrase's words.
    ///   - keys: The words that the list holds, with their popularity.
    /// - Returns: The gain, or nil when the query is no slip in the phrase.
    /// - Throws: `SearchKeyListError` for an empty key.
    private static func gain(_ typed: [String], _ phrase: [String], _ keys: [String: Int]) throws
        -> Int?
    {
        try matcher(keys).phraseSlipGain(of: typed, to: phrase)
    }

    @Test(arguments: [(19, nil), (20, 20), (21, 21)] as [(Int, Int?)])
    internal func `P-SRCH-12 the right word must be 20 more popular than the word typed`(
        more: Int, gain: Int?
    ) throws {
        let keys = ["cream": 60 + more, "crean": 60]
        #expect(try Self.gain(["ice", "crean"], ["ice", "cream"], keys) == gain)
        // A word that the list lacks has the lowest popularity, 1.
        #expect(try Self.gain(["ice", "crean"], ["ice", "cream"], ["cream": 1 + more]) == gain)
    }

    @Test(arguments: [("go", "gp"), ("dog", "dpg"), ("dogs", "dpgs")])
    internal func `P-SRCH-12 the right word of a slip has at least 3 letters`(
        right: String, typed: String
    ) throws {
        let gain = try Self.gain(["hot", typed], ["hot", right], [right: 100])
        #expect(gain == (right.count < 3 ? nil : 99))
    }

    @Test(arguments: [("o", nil), ("or", 99), ("orl", 99), ("orle", 99)] as [(String, Int?)])
    internal func `P-SRCH-12 a last word cut short has at least 2 letters typed`(
        typed: String, gain: Int?
    ) throws {
        #expect(try Self.gain(["new", typed], ["new", "orleans"], ["orleans": 100]) == gain)
    }

    @Test
    internal func `P-SRCH-12 only the last word may be cut, and only one word may differ`() throws {
        let keys = ["new": 100, "orleans": 100, "chili": 100, "pepper": 80, "hot": 60, "pe": 1]
        #expect(try Self.gain(["orl", "new"], ["orleans", "new"], keys) == nil)
        #expect(try Self.gain(["nw", "orl"], ["new", "orleans"], keys) == nil)
        #expect(try Self.gain(["orl"], ["orleans"], keys) == nil)
        // A first word that is a beginning of the right one is no slip (R8-24, K11).
        #expect(try Self.gain(["ch", "pepper"], ["chili", "pepper"], keys) == nil)
        #expect(try Self.gain(["hot", "pe"], ["hot", "pepper"], keys) == 79)
    }
}
