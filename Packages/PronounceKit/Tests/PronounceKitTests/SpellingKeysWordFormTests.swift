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
}
