import Testing

@testable import PronounceKit

/// Tests of syllables (`03` §4).
internal struct SyllabifierTests {
    /// The legal onsets of REQ-SYL-3 that may open any syllable.
    private static let onsets = [
        "pl", "pɹ", "bl", "bɹ", "tɹ", "dɹ", "kl", "kɹ", "ɡl", "ɡɹ", "fl", "fɹ", "θɹ", "ʃɹ", "sl",
        "tw", "dw", "kw", "ɡw", "sw", "θw", "sp", "st", "sk", "sm", "sn", "sf", "spl", "spɹ", "stɹ",
        "skɹ", "skw",
    ]

    /// The legal onsets of REQ-SYL-3 that may open a syllable only before u or ʊ.
    private static let onsetsBeforeU = [
        "pj", "bj", "fj", "vj", "kj", "ɡj", "mj", "hj", "spj", "skj",
    ]

    /// The syllables of a pronunciation's first word, as "onset.nucleus.coda" each.
    ///
    /// - Parameter text: The pronunciation.
    /// - Returns: Each syllable's parts, joined by dots.
    /// - Throws: `IPAError` when it cannot be normalized.
    private static func parts(_ text: String) throws -> [String] {
        try AmericanIPA(text).words[0].map { syllable in
            [syllable.onset, syllable.nucleus, syllable.coda].map { $0.joined() }
                .joined(separator: ".")
        }
    }

    /// Splits a written onset into its phonemes, one letter each.
    ///
    /// - Parameter onset: The onset as written above.
    /// - Returns: Its phonemes.
    private static func phonemes(_ onset: String) -> [String] {
        onset.map { String($0) }
    }

    @Test
    internal func `REQ-SYL-1 each vowel is the nucleus of one syllable`() throws {
        #expect(try Self.parts("aɪˈdiə") == [".aɪ.", "d.i.", ".ə."])
        #expect(try Self.parts("ˈpibədi").count == 3)
    }

    @Test
    internal func `REQ-SYL-2 ah, aw, eh, ih, and uh take a following r`() throws {
        #expect(try Self.parts("ˈpɛɹɪs") == ["p.ɛɹ.", ".ɪ.s"])
        #expect(try Self.parts("ˈpɑɹti") == ["p.ɑɹ.", "t.i."])
        #expect(try Self.parts("ˈkɔɹt.ʃɪp") == ["k.ɔɹ.t", "ʃ.ɪ.p"])
        #expect(try Self.parts("ˈtʊɹɪst") == ["t.ʊɹ.", ".ɪ.st"])
        #expect(try Self.parts("ˈhɪɹoʊ") == ["h.ɪɹ.", ".oʊ."])
    }

    @Test
    internal func `REQ-SYL-2 not when a stressed vowel follows the r`() throws {
        #expect(try Self.parts("ɪˈɹeɪs") == [".ɪ.", "ɹ.eɪ.s"])
        #expect(try Self.parts("əˈɹaɪv") == [".ə.", "ɹ.aɪ.v"])
    }

    @Test
    internal func `REQ-SYL-3 every legal onset opens the next syllable`() throws {
        for onset in Self.onsets {
            #expect(try Self.parts("ˈæ\(onset)ə") == [".æ.", "\(onset).ə."], "\(onset)")
            #expect(LegalOnsets.isLegal(Self.phonemes(onset), before: "ə"))
        }
    }

    @Test
    internal func `REQ-SYL-3 the onsets with j only before u or uh`() throws {
        for onset in Self.onsetsBeforeU {
            #expect(try Self.parts("ˈæ\(onset)u") == [".æ.", "\(onset).u."], "\(onset)")
            #expect(LegalOnsets.isLegal(Self.phonemes(onset), before: "ʊ"))
            #expect(!LegalOnsets.isLegal(Self.phonemes(onset), before: "ə"))
        }
        #expect(try Self.parts("əbˈskjʊɹ") == [".ə.b", "skj.ʊɹ."])
        #expect(try Self.parts("ˈmɛnju") == ["m.ɛ.n", "j.u."])
    }

    @Test
    internal func `REQ-SYL-3 clusters that are not onsets close the previous syllable`() throws {
        #expect(try Self.parts("ɪˈlɛktɹɪk") == [".ɪ.", "l.ɛ.k", "tɹ.ɪ.k"])
        #expect(try Self.parts("ˈpitsə") == ["p.i.t", "s.ə."])
        #expect(try Self.parts("ˈlɛmɪnstɚ") == ["l.ɛ.", "m.ɪ.n", "st.ɚ."])
        #expect(try Self.parts("ˈfɪŋɡɚ") == ["f.ɪ.ŋ", "ɡ.ɚ."])
        // ŋ never opens a syllable on its own.
        #expect(try Self.parts("ˈsɪŋɚ") == ["s.ɪ.ŋ", ".ɚ."])
        #expect(!LegalOnsets.isLegal(["ŋ"], before: "ə"))
        for cluster in [["n", "s"], ["t", "ʃ"], ["l", "ɹ"], ["n", "j"], ["t", "s"]] {
            #expect(!LegalOnsets.isLegal(cluster, before: "u"))
        }
    }

    @Test
    internal func `REQ-SYL-3 consonants at either end of a word stay with it`() throws {
        #expect(try Self.parts("tsuˈnɑmi") == ["ts.u.", "n.ɑ.", "m.i."])
        #expect(try Self.parts("ˈstɹɛŋkθs") == ["stɹ.ɛ.ŋkθs"])
    }

    @Test
    internal func `REQ-SYL-5 syllables do not cross a word space`() throws {
        let ipa = try AmericanIPA("dɪ ˈmɔɪn")
        #expect(ipa.words.map(\.count) == [1, 1])
        #expect(ipa.words[0][0].coda.isEmpty)
        #expect(ipa.words[1][0].onset == ["m"])
    }

    @Test
    internal func `REQ-SYL-2 no other vowel takes a following r (R1-61)`() throws {
        // ə, aɪ, aʊ, ɔɪ, ɝ, and ɚ leave the ɹ to the next syllable: memory, Irish, dowry, Moira.
        #expect(try Self.parts("ˈmɛməɹi") == ["m.ɛ.", "m.ə.", "ɹ.i."])
        #expect(try Self.parts("ˈaɪɹɪʃ") == [".aɪ.", "ɹ.ɪ.ʃ"])
        #expect(try Self.parts("ˈdaʊɹi") == ["d.aʊ.", "ɹ.i."])
        #expect(try Self.parts("ˈmɔɪɹə") == ["m.ɔɪ.", "ɹ.ə."])
        #expect(try Self.parts("ˈkɝɹə") == ["k.ɝ.", "ɹ.ə."])
        #expect(try Self.parts("ˈɛmɚɹəld") == [".ɛ.", "m.ɚ.", "ɹ.ə.ld"])
        // Nor do the vowels a kept form leaves before ɹ (REQ-IPA-10).
        let kept = try AmericanIPA(
            "ˈmæɹi ˈhʌɹi ˈhiɹoʊ ˈmeɪɹi ˈtuɹɪst ˈstoʊɹi", form: .keepingVowelsBeforeR)
        #expect(kept.words.count == 6)
        #expect(kept.words.allSatisfy { $0[0].nucleus.count == 1 && $0[1].onset == ["ɹ"] })
    }

    @Test
    internal func `REQ-SYL-2 a secondary stress after the r stops it in the IPA (D-134)`() throws {
        // Stress marks stand where they stood: D-134 changes the respelling only.
        #expect(try Self.parts("ˈtʊˌɹɪzəm") == ["t.ʊ.", "ɹ.ɪ.", "z.ə.m"])
        #expect(try AmericanIPA("ˈtʊˌɹɪzəm").text == "ˈtʊˌɹɪzəm")
        #expect(try AmericanIPA("ˈtʊɹˌɪzəm").text == "ˈtʊˌɹɪzəm")
    }
}
