import Testing

@testable import PronounceKit

/// Tests of the composed spelling that the lists of names to ask are written in (R8-32).
internal struct SpellingKeysComposedTests {
    @Test(arguments: [
        ("Ro\u{0308}mler", "R\u{00F6}mler"), ("R\u{00F6}mler", "R\u{00F6}mler"),
        ("Bodurog\u{0306}lu", "Boduro\u{011F}lu"), ("Arda", "Arda"), ("", ""),
    ])
    internal func `REQ-KEY-1 a spelling is composed, and its search key does not change`(
        spelling: String, composed: String
    ) {
        #expect(
            Array(SpellingKeys.composed(spelling).unicodeScalars)
                == Array(composed.unicodeScalars))
        #expect(
            SpellingKeys.searchKey(SpellingKeys.composed(spelling))
                == SpellingKeys.searchKey(spelling))
    }
}
