import Testing

@testable import PronounceKit

/// Tests of the edges of `AmericanIPA` (REQ-REV-5, D-492, R8-24).
internal struct AmericanIPAEdgeTests {
    @Test
    internal func `D-492 a sound that keeps its vowels before r is parted in that form`() throws {
        let kept = try AmericanIPA("boʊˈɹweɪ", form: .keepingVowelsBeforeR)
        #expect(kept.withPairsParted(form: .keepingVowelsBeforeR).text == "boʊɹˈweɪ")
        // In the general form the pair is a vowel before r and is read as one.
        #expect(try AmericanIPA("boʊˈɹweɪ").withPairsParted().text == "bɔɹˈweɪ")
    }
}
