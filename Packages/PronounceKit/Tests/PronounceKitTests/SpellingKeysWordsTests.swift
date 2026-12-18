import Testing

@testable import PronounceKit

/// Tests of a query's words as typed, which the lookup corrects and composes (REQ-KEY-5).
internal struct SpellingKeysWordsTests {
    @Test
    internal func `REQ-KEY-5 a query's words as typed match its tokens`() {
        #expect(SpellingKeys.typedWords("Ed  Koch-Smith, ’") == ["Ed", "Koch", "Smith"])
        #expect(SpellingKeys.tokens("Ed  Koch-Smith, ’") == ["ed", "koch", "smith"])
    }
}
