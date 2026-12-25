import Testing

@testable import PronounceKit

/// Tests the syllables that begin with a pair only where a source marks them (REQ-SYL-3, D-492).
@Suite
internal struct MarkedPairsTests {
    /// The stored text and the respelling of a string.
    ///
    /// - Parameter text: The string.
    /// - Returns: Both, in that order.
    /// - Throws: `IPAError` when it cannot be normalized.
    private func said(_ text: String) throws -> [String] {
        let ipa = try AmericanIPA(text)
        return [ipa.text, RespellingConverter.respell(ipa).text]
    }

    @Test(arguments: [
        ("ˌbaʊˈʃjɑŋ", "ˌbaʊˈʃjɑŋ", "bow-SHYAHNG"),
        ("ˌbaʊˈtsaɪ", "ˌbaʊˈtsaɪ", "bow-TSĪ"),
        ("duˈbwɑ", "duˈbwɑ", "doo-BWAH"),
        ("ˌfʌŋˈʃweɪ", "ˌfʌŋˈʃweɪ", "fung-SHWAY"),
        ("ˌdɛˈtswɑn", "ˌdɛˈtswɑn", "deh-TSWAHN"),
    ])
    internal func `REQ-SYL-3 a pair its source marks opens the syllable`(
        given: String, stored: String, respelled: String
    ) throws {
        #expect(try said(given) == [stored, respelled])
        #expect(try said(stored) == [stored, respelled])
    }

    @Test(arguments: [
        ("ˈwɔkˌweɪ", "ˈwɔˌkweɪ", "WAW-kway"),
        ("ˈdɪʃˌwɑʃɚ", "ˈdɪʃˌwɑʃɚ", "DISH-wah-sher"),
        ("ˈmɪljən", "ˈmɪljən", "MIL-yuhn"),
        ("ˌbaʊʃˈjɑŋ", "ˌbaʊʃˈjɑŋ", "bowsh-YAHNG"),
        ("ˈkæˌtsjʊŋ", "ˈkæˌtsjʊŋ", "KA-tsyuung"),
    ])
    internal func `REQ-SYL-3 a pair without a mark before it is cut as before`(
        given: String, stored: String, respelled: String
    ) throws {
        #expect(try said(given) == [stored, respelled])
        #expect(try said(stored) == [stored, respelled])
    }

    @Test
    internal func `REQ-SYL-4 such a syllable gives no consonant to the one before`() throws {
        #expect(try said("ˌmʌˈʃjɛn") == ["ˌmʌˈʃjɛn", "muh-SHYEN"])
        #expect(try said("ˌmʌˈstɑɹ")[1] == "muss-TAR")
    }

    @Test
    internal func `REQ-IPA-7 a mark before an r with a glide blocks table 2-1`() throws {
        #expect(try said("ˌboʊˈɹweɪ") == ["ˌboʊˈɹweɪ", "boh-RWAY"])
        #expect(try said("ˌʃɝˈɹweɪ") == ["ˌʃɝˈɹweɪ", "shur-RWAY"])
        #expect(try said("ˌdɑˈɹwoʊ") == ["ˌdɑˈɹwoʊ", "dah-RWOH"])
        // Where the pair cannot open the syllable, the mark moves and the row applies.
        #expect(try AmericanIPA("ˌboʊˈɹtɑ").text == "ˌbɔɹˈtɑ")
    }

    @Test
    internal func `D-492 the review knows a sound by the older cut`() throws {
        #expect(try AmericanIPA("ˌbaʊˈʃjɑŋ").withPairsParted().text == "ˌbaʊʃˈjɑŋ")
        #expect(try AmericanIPA("ˌbaʊˈtsaɪ").withPairsParted().text == "ˌbaʊtˈsaɪ")
        #expect(try AmericanIPA("ˌboʊˈɹweɪ").withPairsParted().text == "ˌbɔɹˈweɪ")
        let plain = try AmericanIPA("ˈpibədi")
        #expect(plain.withPairsParted() == plain)
    }
}
