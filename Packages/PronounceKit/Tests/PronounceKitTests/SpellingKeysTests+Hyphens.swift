import Testing

@testable import PronounceKit

/// Tests of the hyphens of P-KEY-5 as other packages read them (REQ-ARCH-6, D-276, R3-19).
extension SpellingKeysTests {
    @Test
    internal func `P-KEY-5 the hyphens the pipeline reads are the merge key's, once (R3-19)`() {
        for hyphen in Self.hyphens {
            #expect(SpellingKeys.isHyphen(Character(hyphen)), "\(hyphen)")
        }
        for other in [" ", "_", "~", "/", "\u{00AD}", "\u{2043}", "\u{FE63}", "a"] {
            #expect(!SpellingKeys.isHyphen(Character(other)), "\(other)")
        }
    }
}
