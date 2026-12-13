import Testing

@testable import PronounceKit

/// Tests of the tags (P-ENT-3).
internal struct PronunciationTagTests {
    @Test
    internal func `P-ENT-3 the tag codes`() {
        let codes = [
            "noun", "verb", "adjective", "adverb", "past", "past participle", "present",
            "determiner", "stressed",
        ]
        let tags = codes.compactMap(PronunciationTag.init(code:))
        #expect(tags.map(\.code) == codes)
        #expect(tags.count == codes.count)
        #expect(PronunciationTag(code: "pronoun") == nil)
    }

    @Test
    internal func `P-ENT-3 a usage tag carries its text`() {
        #expect(PronunciationTag(code: "usage:metal") == .usage("metal"))
        #expect(PronunciationTag.usage("metal").code == "usage:metal")
        #expect(PronunciationTag(code: "usage:") == .usage(""))
    }
}
