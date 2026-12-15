import Testing

@testable import PronounceKit

/// Tests of the tags (P-ENT-3).
internal struct PronunciationTagTests {
    @Test
    internal func `P-ENT-3 the tag codes`() {
        let codes = [
            "noun", "verb", "adjective", "adverb", "past", "past participle", "present",
            "determiner", "pronoun", "preposition", "interjection", "conjunction", "numeral",
            "stressed",
        ]
        let tags = codes.compactMap(PronunciationTag.init(code:))
        #expect(tags.map(\.code) == codes)
        #expect(tags.count == codes.count)
        #expect(PronunciationTag(code: "pron") == nil)
    }

    @Test
    internal func `D-98 the five parts of speech added for AmEPD`() {
        let added: [PronunciationTag] = [
            .pronoun, .preposition, .interjection, .conjunction, .numeral,
        ]
        #expect(
            added.map(\.code) == [
                "pronoun", "preposition", "interjection", "conjunction", "numeral",
            ])
        #expect(added.allSatisfy { PronunciationTag(code: $0.code) == $0 })
    }

    @Test
    internal func `P-ENT-3 a usage tag carries its text`() {
        #expect(PronunciationTag(code: "usage:metal") == .usage("metal"))
        #expect(PronunciationTag.usage("metal").code == "usage:metal")
        #expect(PronunciationTag(code: "usage:") == .usage(""))
    }

    @Test
    internal func `D-110 tags sort in P-ENT-3's order with usages last by text`() {
        let tags: [PronunciationTag] = [
            .usage("sound"), .adjective, .usage("metal"), .stressed, .noun, .numeral, .verb,
        ]
        #expect(
            tags.sorted() == [
                .noun, .verb, .adjective, .numeral, .stressed, .usage("metal"), .usage("sound"),
            ])
        #expect(PronunciationTag.usage("Zed") < .usage("apple"))
        #expect(!(PronunciationTag.noun < .noun))
    }

    @Test
    internal func `P-ENT-3 the tags sort in the order the parameter lists them (R1-18)`() {
        // The order is written out here from `00`, not read from the constants.
        let listed: [PronunciationTag] = [
            .noun, .verb, .adjective, .adverb, .past, .pastParticiple, .present, .determiner,
            .pronoun, .preposition, .interjection, .conjunction, .numeral, .stressed,
        ]
        #expect(Array(listed.reversed()).sorted() == listed)
        #expect(KitConstants.tagOrder == listed)
        // Every usage comes after them all.
        #expect(listed.allSatisfy { $0 < .usage("") })
        #expect(
            listed.map(\.code) == [
                "noun", "verb", "adjective", "adverb", "past", "past participle", "present",
                "determiner", "pronoun", "preposition", "interjection", "conjunction", "numeral",
                "stressed",
            ])
    }
}
