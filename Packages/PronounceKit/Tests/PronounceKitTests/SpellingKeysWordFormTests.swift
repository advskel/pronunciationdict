import Testing

@testable import PronounceKit

/// Tests of how many words a query is for the word-form steps (`07` §1 steps 3 and 5, D-301).
internal struct SpellingKeysWordFormTests {
    @Test
    internal func `D-301 words joined only by hyphens are one word for the word forms`() {
        for query in ["mother-in-law's", "pad\u{2013}stand", "walkroute", " Agawam. "] {
            #expect(SpellingKeys.isOneWordForWordForms(query), "\(query)")
        }
        for query in ["Ed Peabody", "blorf, druck", "blorf/druck", "pad - stand", "", "-"] {
            #expect(!SpellingKeys.isOneWordForWordForms(query), "\(query)")
        }
    }

    @Test
    internal func `REQ-WF-5 a name's words keep a hyphen-joined word whole`() {
        // R4-11: *mother-in-law* is one word of the name, not three.
        #expect(SpellingKeys.wordFormWords("Bill mother-in-law") == ["Bill", "mother-in-law"])
        #expect(SpellingKeys.wordFormWords("blorf, druck/zing") == ["blorf", "druck", "zing"])
        #expect(SpellingKeys.wordFormWords("pad - stand") == ["pad", "stand"])
        #expect(SpellingKeys.wordFormWords(" . ").isEmpty)
    }
}
