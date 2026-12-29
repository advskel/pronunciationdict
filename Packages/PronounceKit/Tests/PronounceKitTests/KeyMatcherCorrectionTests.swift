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

    /// The texts a query offers as "Did you mean".
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - keys: The keys and their popularity.
    /// - Returns: The texts, in order.
    /// - Throws: `SearchKeyListError` for an empty key.
    private static func offered(_ query: String, _ keys: [String: Int]) throws -> [String] {
        KeyMatcher(list: try list(keys)).correction(of: query).didYouMean.map(\.text)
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
    internal func `REQ-SRCH-4 D-521 the correction and what is offered come from one walk`()
        throws
    {
        let keys = [
            "water": 200, "watt": 90, "wart": 80, "warr": 70, "wafer": 100, "wat": 100,
            "wade": 130, "worcester": 82,
        ]
        let matcher = KeyMatcher(list: try Self.list(keys))
        for query in ["watr", "wtaer", "wate", "zzzz", "wa", "worcseter", "Watr", "water"] {
            for skipping: Set<String> in [
                [], ["water"], ["watt", "wart"], ["watt", "wart", "warr"],
            ] {
                let near = matcher.nearest(to: query, skipping: skipping)
                #expect(
                    matcher.correction(of: query, among: near)
                        == matcher.correction(of: query, skipping: skipping),
                    "\(query) \(skipping)")
                #expect(near.allSatisfy { !skipping.contains($0.text) }, "\(query) \(skipping)")
            }
        }
        // *watr*: three slips of 0.5, and the far more popular *water* a letter short, 1.0.
        let correction = matcher.correction(of: "watr")
        #expect(correction.automatic == nil)
        #expect(correction.didYouMean.map(\.text) == ["watt", "wart", "water"])
        // The query's own key is never held, and a text turned down is left out of the offer.
        #expect(matcher.nearest(to: "water").map(\.text).contains("water") == false)
        #expect(
            matcher.correction(of: "watr", skipping: ["water"]).didYouMean.map(\.text)
                == ["watt", "wart", "warr"])
    }

    @Test(arguments: [19, 20])
    internal func `P-SRCH-5 D-521 the twenty best whole keys near a query are looked through`(
        slips: Int
    ) throws {
        #expect(KitConstants.correctionMatches == 20)
        // Thirty keys that are a slip to a neighboring key, 0.5 each, from the query, and *sdfh*,
        // a letter short, 1.0, which is far more popular than they are.
        let query = "sdfgh"
        let letters = Array(query)
        var all: [String] = []
        for (place, letter) in letters.enumerated() {
            for neighbor in KitConstants.keyboardNeighbors[letter] ?? "" {
                var slipped = letters
                slipped[place] = neighbor
                all.append(String(slipped))
            }
        }
        #expect(all.count == 30)
        var keys = Dictionary(uniqueKeysWithValues: all.prefix(slips).map { ($0, 100) })
        keys["sdfh"] = 255
        let matcher = KeyMatcher(list: try Self.list(keys))
        let near = matcher.nearest(to: query)
        #expect(near.count == 20)
        let offered = matcher.correction(of: query).didYouMean.map(\.text)
        let best = near.prefix(3).map(\.text)
        if slips == 19 {
            // *sdfh* is the twentieth: it is looked at, and takes the place of the first of the
            // three, which is as popular as the others are.
            #expect(near.last?.text == "sdfh")
            #expect(offered == Array(best.dropFirst()) + ["sdfh"])
        } else {
            // *sdfh* is the twenty-first, and is not seen.
            #expect(!near.map(\.text).contains("sdfh"))
            #expect(offered == best)
        }
    }

    @Test(arguments: [(111, false), (112, true), (113, true), (255, true)])
    internal func `D-307 D-521 a match 0.5 dearer takes the place of the least popular of three`(
        popularity: Int, takesPlace: Bool
    ) throws {
        // *warr* is the least popular of the three best, 70; *water* costs 1.0 and the best 0.5.
        let keys = ["watt": 90, "wart": 80, "warr": 70, "water": popularity]
        #expect(
            try Self.offered("watr", keys)
                == (takesPlace ? ["watt", "wart", "water"] : ["watt", "wart", "warr"]))
    }

    @Test
    internal func `D-307 D-521 a match 1.0 dearer than the best takes no place`() throws {
        // *gatr* is a changed first letter and a letter off the keyboard's neighbors: 1.5.
        let keys = ["watt": 90, "wart": 80, "warr": 70, "gatr": 255]
        let matcher = KeyMatcher(list: try Self.list(keys))
        #expect(matcher.nearest(to: "watr").map(\.cost) == [1, 1, 1, 3])
        #expect(try Self.offered("watr", keys) == ["watt", "wart", "warr"])
    }

    @Test
    internal func `D-307 D-521 the least popular of the three goes, wherever it stands`() throws {
        // The three best by cost are *wart*, *watt*, and *water*; *watt* is the least popular.
        let keys = ["wart": 50, "watt": 40, "water": 200, "wat": 100]
        #expect(try Self.offered("watr", keys) == ["wart", "water", "wat"])
        // Of several that may take its place, the most popular does.
        let several = ["watt": 90, "wart": 80, "warr": 70, "water": 200, "wat": 220]
        #expect(try Self.offered("watr", several) == ["watt", "wart", "wat"])
    }

    @Test
    internal func `D-307 D-521 fewer than three matches are all offered as they are`() throws {
        #expect(try Self.offered("watr", ["watt": 90, "wart": 80]) == ["watt", "wart"])
        #expect(try Self.offered("watr", ["water": 200]) == ["water"])
        #expect(try Self.offered("watr", ["worcester": 82]).isEmpty)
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
