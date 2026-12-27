import Testing

@testable import PronounceKit

/// Tests of the matcher's prices and table stated from the spec's own text, not from the walk's
/// constants, and of its limits (P-SRCH-3, P-SRCH-4, P-SRCH-9, REQ-SRCH-3, REQ-SRCH-5, R3-34).
extension KeyMatcherTests {
    /// P-SRCH-9 as `00-parameters.md` writes it.
    private static let neighborText = """
        q: w a; w: q e a s; e: w r s d; r: e t d f; t: r y f g; y: t u g h; u: y i h j; \
        i: u o j k; o: i p k l; p: o l; a: q w s z; s: w e a d z x; d: e r s f x c; \
        f: r t d g c v; g: t y f h v b; h: y u g j b n; j: u i h k n m; k: i o j l m; \
        l: o p k; z: a s x; x: z c s d; c: x v d f; v: c b f g; b: v n g h; n: b m h j; \
        m: n j k
        """

    /// The number of pairs of neighboring keys in P-SRCH-9.
    private static let neighborPairs = 55

    /// The neighbors of each letter, read from P-SRCH-9's text.
    private static var spelledNeighbors: [Character: Set<Character>] {
        var neighbors: [Character: Set<Character>] = [:]
        for row in neighborText.split(separator: ";") {
            let parts = row.split(separator: ":")
            guard let letter = parts.first?.trimmingPrefix(" ").first,
                let list = parts.dropFirst().first
            else {
                continue
            }
            neighbors[letter] = Set(list.filter { $0 != " " })
        }
        return neighbors
    }

    @Test
    internal func `P-SRCH-9 the keyboard's neighbors are the spec's, all 55 pairs`() {
        let table = KitConstants.keyboardNeighbors.mapValues { Set($0) }
        #expect(table == Self.spelledNeighbors)
        var pairs: Set<String> = []
        for (letter, neighbors) in Self.spelledNeighbors {
            for neighbor in neighbors {
                pairs.insert(String([letter, neighbor].sorted()))
                #expect(Self.spelledNeighbors[neighbor]?.contains(letter) == true)
            }
        }
        #expect(pairs.count == Self.neighborPairs)
    }

    @Test
    internal func `P-SRCH-4 each edit's price, in points`() throws {
        // What a query costs against one key, in points.
        func points(_ query: String, _ key: String) throws -> Double? {
            try Self.cost(query, key).map { Double($0) / 2 }
        }
        // A swap of two neighboring letters.
        #expect(try points("tsart", "start") == 1.0)
        #expect(try points("satrt", "start") == 0.5)
        // A substitution between neighboring keys, and between others.
        #expect(try points("stsrt", "start") == 0.5)
        #expect(try points("stmrt", "start") == 1.0)
        // A letter of the key inserted beside the same letter, and another inserted.
        #expect(try points("stat", "staat") == 0.5)
        #expect(try points("stat", "stamt") == 1.0)
        // A typed letter deleted after the same letter, and another deleted.
        #expect(try points("sttart", "start") == 0.5)
        #expect(try points("stmart", "start") == 1.0)
        // A changed first letter adds 0.5, once, but for a slip to a neighboring key (D-506):
        // d is beside s, p is not.
        #expect(try points("dtart", "start") == 0.5)
        #expect(try points("ptart", "start") == 1.5)
    }

    @Test
    internal func `P-SRCH-3 letters are counted as the walk counts them, code points (R3-36)`() {
        #expect(SpellingKeys.searchKey("한국어").unicodeScalars.count == 8)
        #expect(KeyMatcher.allowedEdits(for: "한국어") == 2)
        #expect(KeyMatcher.allowedEdits(for: "ab") == 0)
        #expect(KeyMatcher.allowedEdits(for: "abc") == 1)
        #expect(KeyMatcher.allowedEdits(for: "abcd") == 1)
        #expect(KeyMatcher.allowedEdits(for: "abcde") == 2)
    }

    @Test
    internal func `REQ-SRCH-3 a letter takes part in at most one edit (D-285)`() throws {
        // Two swaps sharing the n would cost 1.0; one deletion and one insertion cost 2.0.
        let matcher = KeyMatcher(list: try Self.list(["testing": 100]))
        #expect(matcher.correctionMatches(of: "tesntig", count: 1).map(\.cost) == [4])
    }

    @Test
    internal func `REQ-SRCH-5 a walk in a cancelled task gives no matches (R3-34)`() async throws {
        var list = SearchKeyList()
        for index in 0..<1_500 {
            let number = String(index)
            let key = "abcdf" + String(repeating: "0", count: 4 - number.count) + number
            try list.append(key: key, popularity: 1, display: key)
        }
        let matcher = KeyMatcher(list: list)
        #expect(matcher.typoMatches(of: "abcdg", count: 2_000).count == 1_500)
        let cancelled = await Task {
            withUnsafeCurrentTask { task in task?.cancel() }
            return (
                matcher.typoMatches(of: "abcdg", count: 2_000),
                matcher.correctionMatches(of: "abcdf000", count: 2_000)
            )
        }.value
        #expect(cancelled.0.isEmpty)
        #expect(cancelled.1.isEmpty)
    }
}
