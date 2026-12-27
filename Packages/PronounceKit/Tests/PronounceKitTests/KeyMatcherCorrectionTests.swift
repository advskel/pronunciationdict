import Testing

@testable import PronounceKit

/// Tests of typo correction on whole keys (`07` §1 step 4, REQ-SRCH-4, P-SRCH-5, D-245).
internal struct KeyMatcherCorrectionTests {
    /// A list of keys, each its own display text, with popularity 1 unless given.
    ///
    /// - Parameter keys: The keys and their popularity, in any order.
    /// - Returns: The list.
    /// - Throws: `SearchKeyListError` for an empty or repeated key.
    private static func list(_ keys: [String: Int]) throws -> SearchKeyList {
        var list = SearchKeyList()
        for key in keys.keys.sorted(by: { Array($0.utf8).lexicographicallyPrecedes($1.utf8) }) {
            try list.append(key: key, popularity: keys[key] ?? 1, display: key)
        }
        return list
    }

    /// The texts and costs of the whole-key matches of a query.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - keys: The keys and their popularity.
    ///   - count: The most matches.
    /// - Returns: "text cost" for each match.
    /// - Throws: `SearchKeyListError` for an empty key.
    private static func corrections(_ query: String, _ keys: [String: Int], count: Int)
        throws -> [String]
    {
        let matches = KeyMatcher(list: try list(keys)).correctionMatches(of: query, count: count)
        return matches.map { match in "\(match.text) \(match.cost)" }
    }

    /// The texts and costs of up to four whole-key matches of a query.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - keys: The keys and their popularity.
    /// - Returns: "text cost" for each match.
    /// - Throws: `SearchKeyListError` for an empty key.
    private static func corrections(_ query: String, _ keys: [String: Int]) throws -> [String] {
        try corrections(query, keys, count: 4)
    }

    /// The automatic correction of a query, if any.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - keys: The keys and their popularity.
    /// - Returns: The correction's text.
    /// - Throws: `SearchKeyListError` for an empty key.
    private static func automatic(_ query: String, _ keys: [String: Int]) throws -> String? {
        let matcher = KeyMatcher(list: try list(keys))
        return matcher.automaticCorrection(
            in: matcher.correctionMatches(of: query, count: 2))?.text
    }

    @Test
    internal func `REQ-SRCH-4 typo correction compares whole keys, not beginnings`() throws {
        let keys = ["worcester": 82, "worcesterma": 64, "worcestershire": 90]
        #expect(try Self.corrections("worcseter", keys) == ["worcester 1"])
        // The query's own key is no correction.
        #expect(try Self.corrections("worcester", keys) == ["worcesterma 4"])
        #expect(try Self.corrections("ab", ["abc": 100]).isEmpty)
    }

    @Test
    internal func `REQ-SRCH-4 whole-key matches rank by cost, popularity, length, code points`()
        throws
    {
        let keys = ["kotch": 70, "koch": 135, "ketch": 53, "notch": 87, "kitsch": 60]
        #expect(
            try Self.corrections("kotchh", keys, count: 3) == ["kotch 1", "koch 3", "ketch 3"])
    }

    @Test
    internal func `P-SRCH-5 one lowest cost of at most 1.0 corrects automatically`() throws {
        #expect(try Self.automatic("worcseter", ["worcester": 82]) == "worcester")
        // A cost of 1.0 still corrects to a common word; 1.5 does not.
        #expect(try Self.automatic("worcster", ["worcester": 110]) == "worcester")
        #expect(try Self.automatic("porcester", ["worcester": 110]) == nil)
        // Two matches at the lowest cost and the same popularity: no automatic correction.
        #expect(try Self.automatic("kotch", ["koch": 135, "ketch": 135]) == nil)
    }

    @Test
    internal func `D-353 the most popular of tied matches is the correction`() throws {
        // *koch* and *ketch* both cost 1.0 for *kotch*: 42 more popular wins, 41 does not.
        #expect(try Self.automatic("kotch", ["koch": 135, "ketch": 93]) == "koch")
        #expect(try Self.automatic("kotch", ["koch": 135, "ketch": 94]) == nil)
        #expect(try Self.automatic("kotch", ["koch": 135, "ketch": 53, "batch": 255]) == "koch")
        // The other conditions stay: a popularity of at least 64 (D-245).
        #expect(try Self.automatic("kotch", ["koch": 63, "ketch": 1]) == nil)
        // Every other tied match counts, not only the second: the matcher gives the most
        // popular of them second.
        let matcher = KeyMatcher(list: try Self.list(["koch": 135, "ketch": 50, "katch": 100]))
        let matches = matcher.correctionMatches(of: "kotch", count: 4)
        #expect(matches.map(\.text) == ["koch", "katch", "ketch"])
        #expect(matcher.automaticCorrection(in: matches) == nil)
    }

    @Test
    internal func `D-353 wolud is corrected to would though an AI surname ties`() throws {
        // R4-42: *would* and the surname *Woldu* both cost 0.5 for *wolud*.
        let matcher = KeyMatcher(list: try Self.list(["would": 200, "woldu": 60]))
        let correction = matcher.correction(of: "wolud")
        #expect(correction.automatic?.text == "would")
        #expect(correction.didYouMean.map(\.text) == ["would", "woldu"])
    }

    @Test
    internal func `D-506 atore is corrected to store, whose first letter is beside a`() throws {
        // The dictionary's popularities; *Attore*, a letter undoubled, costs 0.5 as well.
        let keys = ["store": 128, "attore": 64, "afore": 55, "adore": 85]
        #expect(try Self.automatic("atore", keys) == "store")
        let matcher = KeyMatcher(list: try Self.list(keys))
        #expect(matcher.typoMatches(of: "atore", count: 1).map(\.text) == ["store"])
    }

    @Test
    internal func `P-SRCH-6 step 4 offers at most three Did you mean words`() throws {
        let keys = ["koch": 100, "ketch": 100, "kutch": 100, "katch": 100]
        let correction = KeyMatcher(list: try Self.list(keys)).correction(of: "kotch")
        #expect(correction.automatic == nil)
        #expect(correction.didYouMean.map(\.text) == ["koch", "katch", "ketch"])
        #expect(KitConstants.didYouMeanCount == 3)
    }

    @Test
    internal func `D-245 an automatic correction has a popularity of at least 64`() throws {
        #expect(try Self.automatic("worcseter", ["worcester": 64]) == "worcester")
        #expect(try Self.automatic("worcseter", ["worcester": 63]) == nil)
    }

    @Test
    internal func `D-490 only a tiny slip is corrected to a word that is not common`() throws {
        // A letter left out costs 1.0, two swapped 0.5.
        #expect(try Self.automatic("worcster", ["worcester": 109]) == nil)
        #expect(try Self.automatic("adress", ["address": 72]) == "address")
        let matcher = KeyMatcher(list: try Self.list(["balwyn": 70]))
        let correction = matcher.correction(of: "balgyn")
        #expect(correction.automatic == nil)
        #expect(correction.didYouMean.map(\.text) == ["balwyn"])
    }

    @Test
    internal func `D-307 a far more popular match 0.5 dearer stops an automatic correction`()
        throws
    {
        let matcher = KeyMatcher(list: try Self.list(["aether": 64, "arthur": 153]))
        #expect(
            matcher.automaticCorrection(in: matcher.correctionMatches(of: "arther", count: 4))
                == nil)
        // 41 more popular is not enough; 1.0 dearer is too dear.
        let close = KeyMatcher(list: try Self.list(["aether": 64, "arthur": 105]))
        #expect(
            close.automaticCorrection(in: close.correctionMatches(of: "arther", count: 4))?.text
                == "aether")
        // R4-10: exactly 42 more popular stops it.
        let edge = KeyMatcher(list: try Self.list(["aether": 64, "arthur": 106]))
        #expect(
            edge.automaticCorrection(in: edge.correctionMatches(of: "arther", count: 4)) == nil)
        let dear = KeyMatcher(list: try Self.list(["worcester": 82, "porchester": 255]))
        #expect(
            dear.automaticCorrection(in: dear.correctionMatches(of: "worcseter", count: 4))?.text
                == "worcester")
    }

    @Test
    internal func `D-249 two keys with one display text count once for P-SRCH-5`() throws {
        var list = SearchKeyList()
        try list.append(key: "einspaenner", popularity: 70, display: "Einspänner")
        try list.append(key: "einspanner", popularity: 70, display: "Einspänner")
        let matcher = KeyMatcher(list: list)
        let matches = matcher.correctionMatches(of: "einspaner", count: 2)
        #expect(matches.map(\.text) == ["Einspänner"])
        #expect(matcher.automaticCorrection(in: matches)?.text == "Einspänner")
    }

    @Test
    internal func `P-SRCH-4 deleting both letters of a pair costs 1.5, as inserting both (R3-33)`()
        throws
    {
        let keys = ["radillo": 100, "radio": 100]
        let matcher = KeyMatcher(list: try Self.list(keys))
        let typed = matcher.correctionMatches(of: "radillo", count: 2)
        #expect(typed.map { "\($0.text) \($0.cost)" } == ["radio 3"])
        #expect(matcher.automaticCorrection(in: typed) == nil)
        #expect(try Self.corrections("radio", keys, count: 2) == ["radillo 3"])
        #expect(try Self.corrections("radilo", keys, count: 2) == ["radillo 1", "radio 2"])
    }

    @Test
    internal func `D-246 a key's popularity is found by key`() throws {
        let matcher = KeyMatcher(list: try Self.list(["web": 117, "webs": 69, "store": 128]))
        #expect(matcher.popularity(ofKey: "web") == 117)
        #expect(matcher.popularity(ofKey: "we") == nil)
        #expect(matcher.popularity(ofKey: "zzz") == nil)
        #expect(matcher.contains(key: "store"))
    }
}
