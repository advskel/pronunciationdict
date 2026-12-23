import Testing

@testable import PronounceKit

/// Tests of which letters of a respelling have a line under them (`03` §5, D-443).
internal struct RespellingTests {
    /// A respelling with its underlined letters in brackets, for comparing.
    ///
    /// - Parameter ipa: The pronunciation.
    /// - Returns: The respelling, such as `[TH]UH`.
    /// - Throws: `IPAError` when the pronunciation is not valid.
    private static func marked(_ ipa: String) throws -> String {
        RespellingConverter.respell(try AmericanIPA(ipa)).runs
            .map { $0.isUnderlined ? "[\($0.letters)]" : $0.letters }
            .joined()
    }

    @Test
    internal func `REQ-RSP-5 the th of this has a line under it, the th of thin none`() throws {
        let rows = [
            ("ðə", "[TH]UH"), ("ˈðɪs", "[TH]ISS"), ("ˈθɪn", "THIN"), ("ˈmʌðɚ", "MU[TH]-er"),
            ("ˈiðɚ", "EE-[th]er"), ("ˈwɪð", "WI[TH]"), ("ˈwɪθ", "WITH"), ("ˈmaʊð", "MOW[TH]"),
            ("ˈmaʊθ", "MOWTH"), ("ˈpibədi", "PEE-buh-dee"),
        ]
        for (ipa, respelling) in rows {
            #expect(try Self.marked(ipa) == respelling, "\(ipa)")
        }
    }

    @Test
    internal func `D-443 only the letters of the sound have the line, whatever is beside it`()
        throws
    {
        let rows = [
            // Beside an h, a t, and the other th.
            ("ˈwɪðˌhoʊld", "WI[TH]-hohld"), ("wɪð ˈhɝ", "wi[th] HUR"), ("ˈwɪððə", "WI[TH]-[th]uh"),
            ("wɪθ ˈðɛm", "with [TH]EM"), ("ˈbæðθ", "BA[TH]TH"), ("ˈbæθð", "BATH[TH]"),
            // A t that ends a syllable before an h is no th, and has no line.
            ("ˈaʊtˌhaʊs", "OWT-howss"),
        ]
        for (ipa, respelling) in rows {
            #expect(try Self.marked(ipa) == respelling, "\(ipa)")
        }
    }

    @Test
    internal func `D-443 the text is the letters alone`() throws {
        let mother = RespellingConverter.respell(try AmericanIPA("ðə ˈmʌðɚ"))
        #expect(mother.text == "thuh MUTH-er")
        // Neighbors drawn the same way are one run.
        #expect(mother.runs.map(\.letters) == ["th", "uh MU", "TH", "-er"])
        #expect(mother.runs.map(\.isUnderlined) == [true, false, true, false])
    }

    @Test
    internal func `REQ-A11Y-1 the voice is given a long i in letters it reads right`() throws {
        let rows = [
            ("waɪnd", "WIGHND"), ("baɪk", "BIGHK"), ("ˈliˌvaɪ", "LEE-vigh"), ("ˈaɪtəm", "EYE-tuhm"),
            ("aɪˈdiə", "eye-DEE-uh"), ("ˈæˌlaɪ", "AL-eye"), ("ˈhaɪ ˈaɪ", "HIGH EYE"),
            ("wɪnd", "WIND"), ("ðə", "THUH"),
        ]
        for (ipa, spoken) in rows {
            #expect(RespellingConverter.respell(try AmericanIPA(ipa)).spoken == spoken, "\(ipa)")
        }
    }
}
