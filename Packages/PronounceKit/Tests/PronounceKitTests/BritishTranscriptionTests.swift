import Testing

@testable import PronounceKit

/// Tests of the check for a British transcription (D-141).
internal struct BritishTranscriptionTests {
    @Test
    internal func `D-141 the examples of the decision`() {
        #expect(BritishTranscription.isLikely("/ˈnəʊ.sɪs/", spelling: "gnosis"))
        #expect(BritishTranscription.isLikely("/əˈkɔːdəntli/", spelling: "accordantly"))
        #expect(!BritishTranscription.isLikely("/ˈliːvə(ɹ)/", spelling: "livre"))
        #expect(!BritishTranscription.isLikely("/kæt/", spelling: "cat"))
    }

    @Test
    internal func `D-141 the vowel əʊ marks a British transcription, with marks inside it`() {
        #expect(BritishTranscription.isLikely("ɡəʊ", spelling: "go"))
        #expect(BritishTranscription.isLikely("ɡə͡ʊ", spelling: "go"))
        #expect(BritishTranscription.isLikely("ɡəʊ̯", spelling: "go"))
        #expect(!BritishTranscription.isLikely("ɡoʊ", spelling: "go"))
        #expect(!BritishTranscription.isLikely("ˈə.ʊ", spelling: "go"))
    }

    @Test
    internal func `D-141 an r after a vowel in the spelling needs an r sound`() {
        for ipa in ["kɑɹ", "kɑr", "kɑɻ", "ˈbʌtɚ", "bɝd", "bɜːd", "t͡ʃɑ˞lz"] {
            #expect(!BritishTranscription.isLikely(ipa, spelling: "Car"), "\(ipa)")
        }
        #expect(BritishTranscription.isLikely("kɑː", spelling: "CAR"))
        #expect(BritishTranscription.isLikely("ˈmɜː", spelling: "myrrh") == false)
        #expect(BritishTranscription.isLikely("ˈmiː", spelling: "myr"))
        #expect(BritishTranscription.isLikely("ˈkaːfe", spelling: "Càrfe"))
        // An r that follows no vowel letter asks for nothing.
        #expect(!BritishTranscription.isLikely("tɹi", spelling: "tree"))
        #expect(!BritishTranscription.isLikely("ˈpiti", spelling: "pity"))
        #expect(!BritishTranscription.isLikely("", spelling: ""))
    }
}
