import Testing

@testable import PronounceKit

/// Tests of the check for a transcription of another accent (D-141, D-198).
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
    @Test
    internal func `D-198 a vowel pair American English lacks is another accent`() {
        let examples = [
            ("/ˈklɔʊ̯z/", "close", "ɔʊ"), ("/ˈhʌɪfən/", "hyphen", "ʌɪ"),
            ("[ˈkʰɛə̯m]", "cam", "ɛə"), ("/ˈɛɪt/", "eight", "ɛɪ"), ("/ˈbɑɪt/", "bite", "ɑɪ"),
            ("/ˈhɑʊs/", "house", "ɑʊ"), ("/ˈɡʌʊt/", "goat", "ʌʊ"),
            ("/ˈluːkə(ʊ)saɪt/", "leukocyte", "əʊ"),
        ]
        for (ipa, spelling, pair) in examples {
            #expect(
                BritishTranscription.evidence(ipa, spelling: spelling) == .vowelPair(pair), "\(ipa)"
            )
        }
        #expect(BritishEvidence.vowelPair("ɛə").description == "vowel pair ɛə")
    }

    @Test
    internal func `D-198 ɪə, ʊə, and ɛə before an r that a vowel follows are another accent`() {
        #expect(
            BritishTranscription.evidence("/pɹɪˈkɛəɹiəs/", spelling: "precarious")
                == .vowelPair("ɛə"))
        #expect(
            BritishTranscription.evidence("/ˈsɪə.ɹi.əs/", spelling: "serious") == .vowelPair("ɪə"))
        #expect(BritishTranscription.evidence("/ˈtʊəɹɪŋ/", spelling: "touring") == .vowelPair("ʊə"))
        // Before an r that no vowel follows, the reader reads them as ɪɹ, ɛɹ, ʊɹ (D-216).
        #expect(BritishTranscription.evidence("/ˈsɪəɹʃə/", spelling: "Saoirse") == nil)
        #expect(BritishTranscription.evidence("/skwɛə(ɹ)/", spelling: "square") == nil)
        // Without an r, ɪə and ʊə are two syllables American English has; ɛə is not.
        #expect(BritishTranscription.evidence("/ˈθiətɚ/", spelling: "theater") == nil)
        #expect(BritishTranscription.evidence("/ˈmɛəɹi/", spelling: "Mary") == .vowelPair("ɛə"))
        #expect(BritishTranscription.evidence("/ˈbɛə/", spelling: "bear") == .vowelPair("ɛə"))
        // The second vowel of aɪ, aʊ, eɪ, oʊ, ɔɪ starts no pair.
        #expect(BritishTranscription.evidence("/ˈfaɪəɹi/", spelling: "fiery") == nil)
        #expect(BritishTranscription.evidence("/ˈtaʊəɹɪŋ/", spelling: "towering") == nil)
    }

    @Test
    internal func `D-198 the r test of D-141 is made word by word`() {
        #expect(
            BritishTranscription.evidence("/ˌnɔːðən ˈsaɪpɹəs/", spelling: "Northern Cyprus")
                == .missingR("Northern"))
        #expect(
            BritishTranscription.evidence("/ˌnɔɹðɚn ˈsaɪpɹəs/", spelling: "Northern Cyprus") == nil)
        // Words that do not line up are judged as a whole, as before.
        #expect(BritishTranscription.evidence("/ˈkɑɹpɑɹk/", spelling: "car park") == nil)
        #expect(
            BritishTranscription.evidence("/ˈkɑːpɑːk/", spelling: "car park")
                == .missingR("car park"))
        #expect(BritishEvidence.missingR("car").description == "no r sound for car")
    }
}
