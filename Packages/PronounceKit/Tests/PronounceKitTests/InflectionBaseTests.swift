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
