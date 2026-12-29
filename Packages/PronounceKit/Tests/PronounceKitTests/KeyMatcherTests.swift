import Testing

@testable import PronounceKit

/// Tests of the suggestion matcher (`07` §2, REQ-SRCH-2, REQ-SRCH-3, P-SRCH-3, P-SRCH-4, D-236).
internal struct KeyMatcherTests {
    /// A list of keys, each its own display text, with popularity 1 unless given.
    ///
    /// - Parameter keys: The keys and their popularity, in any order.
    /// - Returns: The list.
    /// - Throws: `SearchKeyListError` for an empty or repeated key.
    internal static func list(_ keys: [String: Int]) throws -> SearchKeyList {
        var list = SearchKeyList()
        for key in keys.keys.sorted(by: { Array($0.utf8).lexicographicallyPrecedes($1.utf8) }) {
            try list.append(key: key, popularity: keys[key] ?? 1, display: key)
        }
        return list
    }

    /// What one key costs for a query, in half-points, or nil when it is no typo match.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - key: The key.
    /// - Returns: The cost.
    /// - Throws: `SearchKeyListError` for an empty key.
    internal static func cost(_ query: String, _ key: String) throws -> Int? {
        let matcher = KeyMatcher(list: try list([key: 1]))
        return matcher.typoMatches(of: query, count: 1).first?.cost
    }

    @Test
    internal func `P-SRCH-4 each kind of edit costs what it says, beside the plain edit`() throws {
        // A swap against two substitutions.
        #expect(try Self.cost("worcetser", "worcester") == 1)
        // A neighboring key (t, r) against another key (t, p).
        #expect(try Self.cost("worcesrer", "worcester") == 1)
        #expect(try Self.cost("worcesper", "worcester") == 2)
        // A doubled letter against another added letter.
        #expect(try Self.cost("worcesster", "worcester") == 1)
        #expect(try Self.cost("worcesxter", "worcester") == 2)
        // An undoubled letter: the key has the pair, the query one of it.
        #expect(try Self.cost("mississipi", "mississippi") == 1)
        #expect(try Self.cost("misisippi", "mississippi") == 2)
        #expect(try Self.cost("worcster", "worcester") == 2)
    }

    @Test
    internal func `D-236 a changed first letter adds half a point, once`() throws {
        #expect(try Self.cost("owrcester", "worcester") == 2)
        #expect(try Self.cost("porcester", "worcester") == 3)
        #expect(try Self.cost("eorcester", "worcester") == 1)
        #expect(try Self.cost("wworcester", "worcester") == 1)
        #expect(try Self.cost("orcester", "worcester") == 3)
    }

    @Test
    internal func `D-506 only a slip of the first letter itself to a neighboring key is free`()
        throws
    {
        #expect(try Self.cost("atore", "store") == 1)
        // The first letters s and a are neighbors here too, but by a swap, by a letter left out,
        // and by one typed too many.
        #expect(try Self.cost("astore", "satore") == 2)
        #expect(try Self.cost("atore", "satore") == 3)
        #expect(try Self.cost("satore", "atore") == 3)
        // A second edit costs what it does elsewhere.
        #expect(try Self.cost("atoer", "store") == 2)
    }

    @Test
    internal func `P-SRCH-3 the edits allowed follow the letters and digits of the search key`()
        throws
    {
        #expect(KeyMatcher.allowedEdits(for: "wo") == 0)
        #expect(KeyMatcher.allowedEdits(for: "w o'r") == 1)
        #expect(KeyMatcher.allowedEdits(for: "worc") == 1)
        #expect(KeyMatcher.allowedEdits(for: "worce") == 2)
        #expect(KeyMatcher.allowedEdits(for: "peabody ma") == 2)
        // Two letters: none, so no typo match at all.
        #expect(try Self.cost("ow", "worcester") == nil)
        // Three and four letters: one edit, even one that costs 1.5.
        #expect(try Self.cost("xor", "worcester") == 3)
        #expect(try Self.cost("owrc", "worcester") == 2)
        #expect(try Self.cost("oxrc", "worcester") == nil)
        // Five letters: two edits, and no more.
        #expect(try Self.cost("owrcx", "worcester") == 4)
        #expect(try Self.cost("oxrcx", "worcester") == nil)
    }

    @Test
    internal func `REQ-SRCH-2 a key costs its cheapest beginning, not the whole key`() throws {
        // "peab" with x deleted costs 1.0, though the whole key is far from "peabx".
        #expect(try Self.cost("peabx", "peabodymassachusetts") == 2)
        // A key that starts with the query is a true prefix, not a typo match.
        #expect(try Self.cost("peabo", "peabody") == nil)
    }

    @Test
    internal func `REQ-SRCH-2 true prefixes rank by popularity, then length, then code points`()
        throws
    {
        let matcher = KeyMatcher(
            list: try Self.list([
                "wor": 10, "worcester": 200, "word": 200, "world": 230, "work": 200, "worz": 200,
                "wa": 255, "ǃkung": 5,
            ]))
        let texts = matcher.prefixMatches(of: "Wor", count: 5).map(\.text)
        #expect(texts == ["world", "word", "work", "worz", "worcester"])
        #expect(matcher.prefixMatches(of: "wor", count: 3).map(\.cost) == [0, 0, 0])
        #expect(matcher.prefixMatches(of: "ǃku", count: 8).map(\.text) == ["ǃkung"])
        #expect(matcher.prefixMatches(of: " '", count: 8).isEmpty)
    }

    @Test
    internal func `REQ-SRCH-2 typo matches rank by cost, then popularity, then length`() throws {
        let matcher = KeyMatcher(
            list: try Self.list([
                "word": 10, "ward": 250, "wird": 250, "wxrd": 250, "wordy": 10, "worf": 10,
            ]))
        // "wodr": word by a swap (0.5); ward, wird, worf need more.
        let matches = matcher.typoMatches(of: "wodr", count: 8)
        #expect(matches.first?.text == "word")
        #expect(matches.first?.cost == 1)
        #expect(matches.map(\.cost) == matches.map(\.cost).sorted())
        // Equal cost and equal popularity: the shorter key first.
        let equal = matcher.typoMatches(of: "wprd", count: 8)
        #expect(equal.prefix(2).map(\.text) == ["word", "wordy"])
    }

    @Test
    internal func `D-237 a text is given once, and texts already listed are skipped`() throws {
        var list = SearchKeyList()
        try list.append(key: "peabodyma", popularity: 64, display: "Peabody, Massachusetts")
        try list.append(
            key: "peabodymassachusetts", popularity: 64, display: "Peabody, Massachusetts")
        try list.append(key: "peabodyx", popularity: 1, display: "peabodyx")
        let matcher = KeyMatcher(list: list)
        #expect(
            matcher.prefixMatches(of: "peabody", count: 8).map(\.text) == [
                "Peabody, Massachusetts", "peabodyx",
            ])
        #expect(
            matcher.prefixMatches(of: "peabody", count: 8, skipping: ["peabodyx"]).map(\.text)
                == ["Peabody, Massachusetts"])
        #expect(
            matcher.typoMatches(of: "peabodu", count: 8, skipping: ["Peabody, Massachusetts"])
                .map(\.text) == ["peabodyx"])
    }

    @Test(arguments: [false, true])
    internal func `REQ-SRCH-3 the walk agrees with each key's own edit distance`(wholeKeys: Bool)
        throws
    {
        var generator = SplitMix(seed: 13)
        // A digit and a letter of two bytes, beside letters with and without neighbors (R3-34).
        let letters = Array("abcdsx1ж")
        var keys: [String: Int] = [:]
        while keys.count < 400 {
            let length = Int.random(in: 1...7, using: &generator)
            let key = String(
                (0..<length).map { _ in letters.randomElement(using: &generator) ?? "a" })
            keys[key] = Int.random(in: 1...255, using: &generator)
        }
        let list = try Self.list(keys)
        let matcher = KeyMatcher(list: list)
        let spellings = keys.keys.sorted().filter { $0.count > 3 }
        for round in 0..<100 {
            let length = Int.random(in: 3...6, using: &generator)
            var typed = (0..<length).map { _ in letters.randomElement(using: &generator) ?? "a" }
            if round.isMultiple(of: 2), let key = spellings.randomElement(using: &generator) {
                // A key with one letter typed two places too late, and perhaps one more slip.
                typed = Array(key)
                let place = Int.random(in: 0..<typed.count - 2, using: &generator)
                typed.insert(typed.remove(at: place), at: place + 2)
                if round.isMultiple(of: 4) {
                    typed[Int.random(in: typed.indices, using: &generator)] = "a"
                }
            }
            let query = String(typed)
            let walked =
                wholeKeys
                ? matcher.correctionMatches(of: query, count: list.count)
                : matcher.typoMatches(of: query, count: list.count)
            var expected: [String: Int] = [:]
            for key in keys.keys {
                let cost =
                    wholeKeys
                    ? ReferenceDistance.cost(of: query, wholeKey: key)
                    : key.hasPrefix(query)
                        ? nil : ReferenceDistance.cost(of: query, beginningOf: key)
                if let cost, cost > 0 {
                    expected[key] = cost
                }
            }
            let found = Dictionary(uniqueKeysWithValues: walked.map { ($0.text, $0.cost) })
            let differing = Set(found.keys).union(expected.keys).filter { key in
                found[key] != expected[key]
            }
            // With room for only a few, the walk skips branches and keeps the same best ones.
            let few =
                wholeKeys
                ? matcher.correctionMatches(of: query, count: 8)
                : matcher.typoMatches(of: query, count: 8)
            #expect(few.map(\.text) == Array(walked.prefix(8).map(\.text)), "query \(query)")
            #expect(differing.isEmpty, "query \(query): \(differing.sorted())")
        }
    }
}
