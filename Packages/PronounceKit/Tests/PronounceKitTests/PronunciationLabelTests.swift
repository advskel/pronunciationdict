import Testing

@testable import PronounceKit

/// Tests of the labels (P-ENT-2).
internal struct PronunciationLabelTests {
    @Test
    internal func `P-ENT-2 the label codes`() {
        let codes = [
            "common", "also", "local", "self", "american", "original", "derived",
            "derived main", "ai", "guess",
        ]
        #expect(Set(PronunciationLabel.allCases.map(\.code)) == Set(codes))
        #expect(
            Set(codes.compactMap(PronunciationLabel.init(code:)))
                == Set(PronunciationLabel.allCases))
        #expect(PronunciationLabel(code: "own") == nil)
    }

    @Test
    internal func `REQ-IPA-10 local and own keep the vowel before r`() {
        let keeping = PronunciationLabel.allCases.filter(\.keepsVowelsBeforeR)
        #expect(Set(keeping) == [.local, .own])
        #expect(PronunciationLabel.recordLabels == [.local, .own, .original])
    }
}
