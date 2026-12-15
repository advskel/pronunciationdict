import Testing

@testable import PronounceKit

/// Tests of a pronunciation's phonemes and syllables by word, for the importers (REQ-IMP-4).
internal struct AmericanIPAWordsTests {
    @Test
    internal func `REQ-IMP-4 a pronunciation gives its phonemes and syllables by word`() throws {
        let ipa = try AmericanIPA("dɪ ˈmɔɪn")
        #expect(ipa.phonemesByWord == [["d", "ɪ"], ["m", "ɔɪ", "n"]])
        #expect(ipa.syllableCounts == [1, 1])
        #expect(try AmericanIPA("ˈpibədi").syllableCounts == [3])
        #expect(try AmericanIPA("ˈpibədi").phonemesByWord.first?.first == "p")
    }
}
