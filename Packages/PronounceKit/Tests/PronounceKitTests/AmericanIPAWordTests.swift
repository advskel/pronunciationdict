import Testing

@testable import PronounceKit

/// Tests of one word cut out of a longer pronunciation (REQ-MRG-12, D-401).
internal struct AmericanIPAWordTests {
    @Test
    internal func `D-401 a word cut from a longer name has the marks of a word alone`() throws {
        let cut = { (text: String, index: Int) throws(IPAError) in
            try AmericanIPA(text).word(at: index)?.text
        }
        #expect(try cut("ˈdɑɹioʊ nəˈhɑɹɪs", 0) == "ˈdɑɹioʊ")
        #expect(try cut("ˈdɑɹioʊ nəˈhɑɹɪs", 1) == "nəˈhɑɹɪs")
        // A lone syllable has no mark, and a secondary stress alone becomes the primary.
        #expect(try cut("ˈɑɹjə ˈstɑɹk", 1) == "stɑɹk")
        #expect(try cut("stɛˌlæntɪs ˌnɔɹθ əˈmɛɹɪkə", 0) == "stɛˈlæntɪs")
        #expect(try cut("ˌzæfəˌneɪθ ˈpɑneɪ", 0) == "ˈzæfəˌneɪθ")
        // A word of two syllables without a mark has no pronunciation of its own.
        #expect(try cut("ˈmɑstɚ əvðə ˈwɝld", 1) == nil)
        #expect(try cut("ˈdɑɹioʊ", 1) == nil)
    }

    @Test
    internal func `D-401 a word keeps its vowel before r in the form that keeps it`() throws {
        let local = IPAForm.keepingVowelsBeforeR
        let whole = try AmericanIPA("ˈhæɹi ˈsmɪθ", form: local)
        #expect(whole.word(at: 0, form: local)?.text == "ˈhæɹi")
        #expect(whole.word(at: 0)?.text == "ˈhɛɹi")
    }
}
