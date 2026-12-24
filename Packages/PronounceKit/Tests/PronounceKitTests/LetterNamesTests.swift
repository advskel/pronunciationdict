import Testing

@testable import PronounceKit

/// Tests of the initialisms written with their letters apart (REQ-IPA-11, D-459).
internal struct LetterNamesTests {
    /// The pronunciation of a spelling with its letters apart.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation, in the stored form.
    ///   - spelling: The spelling.
    /// - Returns: The text.
    /// - Throws: `IPAError` for a pronunciation that is not valid.
    private static func apart(_ ipa: String, in spelling: String) throws -> String {
        let american = try AmericanIPA(ipa)
        #expect(american.text == ipa)
        return american.withLettersApart(in: spelling).text
    }

    @Test(arguments: [
        ("DNA", "ˌdiˌɛˈneɪ", "ˌdi ˌɛn ˈeɪ"), ("USSR", "ˌjuˌɛˌsɛˈsɑɹ", "ˌju ˌɛs ˌɛs ˈɑɹ"),
        ("H&M", "ˌeɪtʃəˈnɛm", "ˌeɪtʃ ən ˈɛm"), ("PS4", "ˌpiˌɛˈsfɔɹ", "ˌpi ˌɛs ˈfɔɹ"),
        ("WWF", "ˌdʌbəljuˌdʌbjuˈɛf", "ˌdʌbəlju ˌdʌbju ˈɛf"), ("a.m.", "ˌeɪˈɛm", "ˌeɪ ˈɛm"),
        ("PhD", "ˈpiˌeɪtʃˈdi", "ˌpi ˌeɪtʃ ˈdi"), ("ok", "oʊˈkeɪ", "oʊ ˈkeɪ"),
    ])
    internal func `REQ-IPA-11 each letter of an initialism is a word`(
        spelling: String, ipa: String, expected: String
    ) throws {
        #expect(try Self.apart(ipa, in: spelling) == expected)
        #expect(AmericanIPA.isValid(expected))
        // What stands apart already stays.
        #expect(try Self.apart(expected, in: spelling) == expected)
    }

    @Test
    internal func `REQ-IPA-11 the respelling keeps each letter's name`() throws {
        let hiv = try AmericanIPA("ˌeɪˌtʃaɪˈvi")
        #expect(RespellingConverter.respell(hiv).text == "ay-chī-VEE")
        #expect(
            RespellingConverter.respell(hiv.withLettersApart(in: "HIV")).text
                == "aych ī VEE")
    }

    @Test
    internal func `REQ-IPA-11 of several main stresses the last stays`() throws {
        #expect(try Self.apart("ˈɛˈmaɪˈti", in: "MIT") == "ˌɛm ˌaɪ ˈti")
        // A source that stresses another letter keeps it.
        #expect(try Self.apart("ˈdiˌdʒeɪ", in: "DJ") == "ˈdi ˌdʒeɪ")
    }

    @Test
    internal func `REQ-IPA-11 the s of a plural stays with the last letter`() throws {
        #expect(try Self.apart("ˈtiˈviz", in: "TVs") == "ˌti ˈviz")
        #expect(try Self.apart("ˌtiˈviz", in: "tvs") == "ˌti ˈviz")
        #expect(try Self.apart("ˌdiˌɛˈmɛs", in: "DMs") == "ˌdi ˌɛm ˈɛs")
        // The s of iOS is a letter, not a plural's.
        #expect(try Self.apart("ˈaɪoʊs", in: "iOS") == "ˈaɪoʊs")
    }

    @Test
    internal func `REQ-IPA-11 a word that sounds like its letters stays whole`() throws {
        for (spelling, ipa) in [
            ("emu", "ˈiɛˌmju"), ("Io", "ˈaɪoʊ"), ("oo", "ˈoʊoʊ"), ("NASA", "ˈnæsə"), ("us", "ʌs"),
        ] {
            #expect(try Self.apart(ipa, in: spelling) == ipa)
        }
    }

    @Test
    internal func `REQ-IPA-11 an initialism within a phrase has its letters apart`() throws {
        #expect(try Self.apart("ˌɛsˈdi ˌkɑɹd", in: "SD card") == "ˌɛs ˈdi ˌkɑɹd")
        #expect(
            try Self.apart("ˌdʒeɪˌɛˈmɑɹ ˈmjuzɪk", in: "JMR Music") == "ˌdʒeɪ ˌɛm ˈɑɹ ˈmjuzɪk")
        // With other words than the spelling has, nothing says which are the letters.
        #expect(try Self.apart("ˌɛs ˈdi ˌkɑɹd", in: "SD card") == "ˌɛs ˈdi ˌkɑɹd")
    }

    @Test
    internal func `REQ-REV-12 a spelling said by its letters is written in capitals`() throws {
        #expect(try AmericanIPA("ˌdiˌiˈeɪ").initialism(of: "Dea") == "DEA")
        #expect(try AmericanIPA("ˌaɪˌpiˈoʊz").initialism(of: "Ipos") == "IPOs")
        #expect(try AmericanIPA("ˌiˌɛˈmɛs").initialism(of: "ems") == "EMS")
        for (spelling, ipa) in [
            ("Avers", "əˈvɝz"), ("Nepa", "ˈnipə"), ("emu", "ˈiˌmju"), ("dea mia", "ˌdiˌiˈeɪ"),
        ] {
            #expect(try AmericanIPA(ipa).initialism(of: spelling) == nil)
        }
    }
}
