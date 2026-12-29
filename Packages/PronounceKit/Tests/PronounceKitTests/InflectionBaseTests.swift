import Testing

@testable import PronounceKit

/// Tests of the bases inflection tries (`07` §3, REQ-WF-1, P-WF-1, D-244).
internal struct InflectionBaseTests {
    /// The texts of a query's bases, in order.
    ///
    /// - Parameter query: The query.
    /// - Returns: Each base's text and ending.
    private static func bases(_ query: String) -> [String] {
        InflectionBase.candidates(of: query).map { base in
            switch base.ending {
            case .ing:
                base.text + " +ing"

            case .past:
                base.text + " +d"

            case .plural:
                base.text + " +s"
            }
        }
    }

    @Test
    internal func `REQ-WF-1 each base rule, in the order of D-244`() {
        #expect(Self.bases("boxes") == ["boxe +s", "box +s"])
        #expect(Self.bases("parties") == ["partie +s", "parti +s", "party +s"])
        #expect(Self.bases("peabody's") == ["peabody +s"])
        #expect(Self.bases("boys'") == ["boy +s"])
        #expect(Self.bases("based") == ["base +d", "bas +d"])
        #expect(Self.bases("hurried") == ["hurrie +d", "hurri +d", "hurry +d"])
        #expect(Self.bases("biting") == ["bite +ing", "bit +ing"])
    }

    @Test
    internal func `REQ-WF-1 a doubled final consonant is undone right after its base`() {
        #expect(Self.bases("stopped") == ["stoppe +d", "stopp +d", "stop +d"])
        #expect(Self.bases("running") == ["runne +ing", "runn +ing", "run +ing"])
        // A doubled vowel is not undone.
        #expect(Self.bases("seeing") == ["seee +ing", "see +ing"])
    }

    @Test
    internal func `REQ-WF-1 endings are found in any case, and the base keeps the typed case`() {
        #expect(Self.bases("PEABODYS") == ["PEABODY +s"])
        #expect(Self.bases("Harry’s") == ["Harry +s"])
    }

    @Test
    internal func `REQ-WF-1 the ending is judged without what the search key ignores (R3-12)`() {
        let plain = Self.bases("delulus")
        #expect(plain == ["delulu +s"])
        #expect(Self.bases("delulus.") == plain)
        #expect(Self.bases("delulus?") == plain)
        #expect(Self.bases("delulus!\"") == plain)
        #expect(Self.bases("running…") == Self.bases("running"))
        // An apostrophe after the s is the possessive's, not punctuation.
        #expect(Self.bases("boys'.") == ["boy +s"])
    }

    @Test(
        arguments: [
            // After s, x, z, ch, and sh a bare s is no ending, in any case.
            ("adamss", []), ("ADAMSS", []), ("glasss", []), ("foxs", []), ("FOXS", []),
            ("buzzs", []), ("churchs", []), ("Churchs", []), ("CHURCHS", []), ("dishs", []),
            ("DISHS", []),
            // After any other letter it is, a lone c or h included.
            ("cats", ["cat +s"]), ("tics", ["tic +s"]), ("sleuths", ["sleuth +s"]),
            ("bahs", ["bah +s"]), ("Adams", ["Adam +s"]), ("ADAMS", ["ADAM +s"]),
            ("ladys", ["lady +s"]), ("maybes", ["maybe +s", "mayb +s"]),
        ] as [(String, [String])])
    internal func `REQ-WF-1 D-513 a bare s is taken off only where English has one`(
        query: String, bases: [String]
    ) {
        #expect(Self.bases(query) == bases)
    }

    @Test(
        arguments: [
            // The plural of such a word is its stem and es, whatever the stem ends in.
            ("boxes", ["boxe +s", "box +s"]), ("churches", ["churche +s", "church +s"]),
            ("dishes", ["dishe +s", "dish +s"]), ("buzzes", ["buzze +s", "buzz +s"]),
            ("classes", ["classe +s", "class +s"]), ("ADAMSES", ["ADAMSE +s", "ADAMS +s"]),
        ] as [(String, [String])])
    internal func `REQ-WF-1 D-513 es is taken off after any letter`(
        query: String, bases: [String]
    ) {
        #expect(Self.bases(query) == bases)
    }

    @Test(
        arguments: [
            // A bare d is no ending but after an e, in any case.
            ("richardd", []), ("RICHARDD", []), ("Tomd", []), ("adamd", []), ("sandd", []),
            ("freed", ["free +d", "fre +d"]), ("FREED", ["FREE +d", "FRE +d"]),
            ("Wade", []), ("agreed", ["agree +d", "agre +d"]), ("based", ["base +d", "bas +d"]),
            ("jumped", ["jumpe +d", "jump +d"]),
            ("hurried", ["hurrie +d", "hurri +d", "hurry +d"]),
        ] as [(String, [String])])
    internal func `REQ-WF-1 D-513 a bare d is taken off only after an e`(
        query: String, bases: [String]
    ) {
        #expect(Self.bases(query) == bases)
    }

    @Test
    internal func `REQ-WF-1 D-513 of every letter before it only an e lets a bare d come off`() {
        for letter in "abcdefghijklmnopqrstuvwxyz" {
            let expected = letter == "e" ? ["tome +d", "tom +d"] : []
            #expect(Self.bases("tom\(letter)d") == expected, "\(letter)")
        }
    }

    @Test
    internal func `REQ-WF-1 D-513 of every letter only s, x, z, ch, and sh stop a bare s`() {
        for letter in "abcdefghijklmnopqrstuvwxyz" {
            let expected: [String]
            switch letter {
            case "s", "x", "z":
                expected = []

            case "e":
                expected = ["tome +s", "tom +s"]

            default:
                expected = ["tom\(letter) +s"]
            }
            #expect(Self.bases("tom\(letter)s") == expected, "\(letter)")
        }
        // Two letters: ch and sh stop it, in any case, and no other pair that ends in h does.
        for pair in ["ch", "sh", "CH", "Sh"] {
            #expect(Self.bases("tom\(pair)s").isEmpty, "\(pair)")
        }
        for pair in ["th", "ph", "gh", "wh", "kh", "ck", "sc"] {
            #expect(Self.bases("tom\(pair)s") == ["tom\(pair) +s"], "\(pair)")
        }
    }

    @Test(
        arguments: [
            // An apostrophe typed before the ending says that it is one all the same.
            ("Tom'd", ["Tom +d"]), ("Tom\u{2019}d", ["Tom +d"]), ("tom'd", ["tom +d"]),
            ("Tomd", []), ("Marx's", ["Marx +s"]),
            ("Marx\u{2019}s", ["Marx +s"]), ("Marxs", []), ("Marx'", []),
            // A base of less than three letters is none, with or without it: *OK'd*.
            ("OK'd", []),
        ] as [(String, [String])])
    internal func `REQ-WF-1 D-513 an apostrophe typed before the ending says it is one`(
        query: String, bases: [String]
    ) {
        #expect(Self.bases(query) == bases)
    }

    @Test
    internal func `P-WF-1 a base has at least three letters`() {
        #expect(Self.bases("cats") == ["cat +s"])
        #expect(Self.bases("bus").isEmpty)
        #expect(Self.bases("ox's").isEmpty)
        #expect(Self.bases("walk").isEmpty)
    }

    @Test
    internal func `REQ-FLOW-9 signs the search key ignores do not hide a possessive's ending`() {
        for text in ["elmo's", "ELMO'S", "elmo's?", "elmo\u{2019}s.", "elmo's!? "] {
            #expect(SpellingKeys.endsInPossessive(text), "\(text)")
        }
        for text in ["elmos", "elmos?", "elmos'", "boys'?", "'s's x", "?", ""] {
            #expect(!SpellingKeys.endsInPossessive(text), "\(text)")
        }
        #expect(SpellingKeys.withoutIgnoredEnd("elmo's?") == "elmo's")
        #expect(SpellingKeys.withoutIgnoredEnd("boys'?") == "boys'")
        #expect(SpellingKeys.withoutIgnoredEnd("?!").isEmpty)
    }
}
