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
        // A swap and a slip of the swapped t to r would cost 1.0; a t left out and a second r typed
        // cost 1.5.
        let matcher = KeyMatcher(list: try Self.list(["start": 100]))
        #expect(matcher.correctionMatches(of: "sarrt", count: 1).map(\.cost) == [3])
    }

    @Test(
        arguments: [
            // Two places to the right and to the left, at a word's end and in its middle.
            (["lechitin", "lecithin"], 2), (["tesntig", "testing"], 2), (["wrigth", "wright"], 1),
            (["aldofo", "adolfo"], 2), (["worcesert", "worcester"], 2),
            // Its first letter changes too, once.
            (["orwcester", "worcester"], 3), (["rwocester", "worcester"], 3),
            // Three places are two edits, or two moves.
            (["worctere", "worcester"], nil), (["lehitcin", "lecithin"], 4),
            // Beside a swap, and beside a letter left out.
            (["lechitni", "lecithin"], 3), (["lechitn", "lecithin"], 4),
        ] as [([String], Int?)])
    internal func `P-SRCH-4 a letter typed two places from where it belongs costs 1.0 (D-507)`(
        words: [String], cost: Int?
    ) throws {
        let matcher = KeyMatcher(list: try Self.list([words[1]: 100]))
        #expect(matcher.correctionMatches(of: words[0], count: 1).first?.cost == cost)
        #expect(ReferenceDistance.cost(of: words[0], wholeKey: words[1]) == cost)
    }

    @Test
    internal func `D-507 a moved letter is one edit, so three letters may have one`() throws {
        let matcher = KeyMatcher(list: try Self.list(["cat": 100, "tack": 90]))
        // "atc" is *cat* with its c typed last, at 1.0, and a changed first letter.
        #expect(matcher.correctionMatches(of: "atc", count: 1).map(\.text) == ["cat"])
        #expect(matcher.correctionMatches(of: "atc", count: 1).map(\.cost) == [3])
        // As the beginning of a key too: *tack* costs a letter left out.
        #expect(matcher.typoMatches(of: "act", count: 2).map(\.cost) == [2, 3])
    }

    @Test
    internal func `REQ-SRCH-5 a walk in a cancelled task gives no matches (R3-34)`() async throws {
        var list = SearchKeyList()
        for index in 0..<1_500 {
            let number = String(index)
            let key = "abcdf" + String(repeating: "0", count: 4 - number.count) + number
            try list.append(key: key, popularity: 1, display: key)
        }
        var numbers = SearchKeyList()
        for index in 0..<2_000 {
            let key = "0000" + String(UnicodeScalar(UInt32(0x4E00 + index)) ?? "x")
            try numbers.append(key: key, popularity: 1, display: key)
        }
        let matcher = KeyMatcher(list: list)
        #expect(matcher.typoMatches(of: "abcdg", count: 2_000).count == 1_500)
        let whole = KeyMatcher(list: numbers)
        #expect(whole.correctionMatches(of: "0000", count: 2_000).count > 1_024)
        let cancelled = await Task {
            withUnsafeCurrentTask { task in task?.cancel() }
            return (
                matcher.typoMatches(of: "abcdg", count: 2_000),
                whole.correctionMatches(of: "0000", count: 2_000)
            )
        }.value
        #expect(cancelled.0.isEmpty)
        #expect(cancelled.1.isEmpty)
    }
}
