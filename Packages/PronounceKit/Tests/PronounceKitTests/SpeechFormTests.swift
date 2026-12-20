import Testing

@testable import PronounceKit

/// Tests of the speech form and its pairing with the spelling (`03` §8).
internal struct SpeechFormTests {
    /// Table 8.1: the 20 words of table 6.1, their IPA, and their speech forms (D-338).
    private static let table: [SpeechVector] = [
        SpeechVector(word: "Peabody", ipa: "ˈpibədi", speech: "ˈpi.bə.di"),
        SpeechVector(word: "Worcester", ipa: "ˈwʊstɚ", speech: "ˈwʊ.stɚ"),
        SpeechVector(word: "Leominster", ipa: "ˈlɛmɪnstɚ", speech: "ˈlɛ.mɪn.stɚ"),
        SpeechVector(word: "Billerica", ipa: "bɪlˈɹɪkə", speech: "bɪl.ˈɹɪ.kə"),
        SpeechVector(word: "Koch", ipa: "kɑtʃ", speech: "kɑt\u{361}ʃ"),
        SpeechVector(word: "drawing", ipa: "ˈdɹɔ.ɪŋ", speech: "ˈdɹɔ.ɪŋ"),
        SpeechVector(word: "courtship", ipa: "ˈkɔɹt.ʃɪp", speech: "ˈkɔɹt.ʃɪp"),
        SpeechVector(word: "pho", ipa: "fʌ", speech: "fʌ"),
        SpeechVector(word: "Houston", ipa: "ˈhaʊstən", speech: "ˈha\u{361}ʊ.stən"),
        SpeechVector(word: "Yarmouth", ipa: "ˈjɑɹməθ", speech: "ˈjɑɹ.məθ"),
        SpeechVector(word: "Cairo", ipa: "ˈkɛɹoʊ", speech: "ˈkɛɹ.o\u{361}ʊ"),
        SpeechVector(word: "Saoirse", ipa: "ˈsɪɹʃə", speech: "ˈsɪɹ.ʃə"),
        SpeechVector(word: "Missouri", ipa: "mɪˈzʊɹə", speech: "mɪ.ˈzʊɹ.ə"),
        SpeechVector(word: "Versailles", ipa: "vɚˈseɪlz", speech: "vɚ.ˈse\u{361}ɪlz"),
        SpeechVector(word: "Southwark", ipa: "ˈsʌðɚk", speech: "ˈsʌ.ðɚk"),
        SpeechVector(word: "La Jolla", ipa: "lə ˈhɔɪə", speech: "lə ˈhɔ\u{361}ɪ.ə"),
        SpeechVector(word: "Mount Desert", ipa: "ˌmaʊnt dɪˈzɝt", speech: "ˌma\u{361}ʊnt dɪ.ˈzɝt"),
        SpeechVector(word: "Baton Rouge", ipa: "ˌbætən ˈɹuʒ", speech: "ˌbæ.tən ˈɹuʒ"),
        SpeechVector(word: "Guyana", ipa: "ɡaɪˈænə", speech: "ɡa\u{361}ɪ.ˈæ.nə"),
        SpeechVector(word: "Beijing", ipa: "beɪˈdʒɪŋ", speech: "be\u{361}ɪ.ˈd\u{361}ʒɪŋ"),
    ]

    /// Table 8.2: spellings, their IPA, and each part with its speech form (D-339).
    private static let pairs: [SpeechVector] = [
        SpeechVector(word: "Baton Rouge", ipa: "ˌbætən ˈɹuʒ", speech: "Baton=ˌbæ.tən Rouge=ˈɹuʒ"),
        SpeechVector(word: "Wilkes-Barre", ipa: "ˈwɪlksbɛɹi", speech: "Wilkes-Barre=ˈwɪlks.bɛɹ.i"),
        SpeechVector(
            word: "Aix-en-Provence",
            ipa: "ˌeɪks ɑn pɹoʊˈvɑns",
            speech: "Aix=ˌe\u{361}ɪks en=ɑn Provence=pɹo\u{361}ʊ.ˈvɑns"
        ),
        SpeechVector(word: "Fond du Lac", ipa: "ˈfɑndəlæk", speech: "Fond du Lac=ˈfɑn.də.læk"),
        SpeechVector(word: "Grand Prix", ipa: "ɡɹænˈpɹi", speech: "Grand Prix=ɡɹæn.ˈpɹi"),
        SpeechVector(word: "etc.", ipa: "ɪt ˈsɛtɹə", speech: "etc.=ɪt ˈsɛ.tɹə"),
    ]

    /// Each part of a spelling as text, with its speech form.
    ///
    /// - Parameters:
    ///   - spelling: A spelling.
    ///   - ipa: Its pronunciation, in the stored form.
    ///   - form: The form the pronunciation is in.
    /// - Returns: The parts.
    /// - Throws: An error if the IPA is not valid.
    private static func parts(
        _ spelling: String, _ ipa: String, form: IPAForm = .generalAmerican
    ) throws -> [String] {
        try SpeechForm.parts(of: spelling, saying: AmericanIPA(ipa, form: form)).map { part in
            "\(spelling[part.range])=\(part.speechForm)"
        }
    }

    @Test
    internal func `REQ-SPK-1 table 8.1 gives each word's speech form`() throws {
        for row in Self.table {
            let words = SpeechForm.words(of: try AmericanIPA(row.ipa))
            #expect(words.joined(separator: " ") == row.speech, "\(row.word)")
        }
    }

    @Test
    internal func `REQ-SPK-1 a tie bar joins the two letters of each two-letter phoneme`() throws {
        let words = SpeechForm.words(of: try AmericanIPA("ˈtʃɔɪsˌaʊtˌdʒoʊˌpeɪ"))
        #expect(words == ["ˈt\u{361}ʃɔ\u{361}ɪ.ˌsa\u{361}ʊt.ˌd\u{361}ʒo\u{361}ʊ.ˌpe\u{361}ɪ"])
    }

    @Test
    internal func `REQ-SPK-1 a one-syllable word alone has no mark and in a phrase keeps it`()
        throws
    {
        #expect(SpeechForm.words(of: try AmericanIPA("ˈkɑtʃ")) == ["kɑt\u{361}ʃ"])
        #expect(SpeechForm.words(of: try AmericanIPA("ˌmaʊnt dɪˈzɝt"))[0] == "ˌma\u{361}ʊnt")
    }

    @Test
    internal func `REQ-SPK-1 a local pronunciation keeps its vowel before r`() throws {
        let local = try AmericanIPA("ˈmæɹi", form: .keepingVowelsBeforeR)
        #expect(SpeechForm.words(of: local) == ["ˈmæ.ɹi"])
    }

    @Test
    internal func `REQ-SPK-1 a dot between syllables that keeps t and sh apart stays`() throws {
        // The dot falls between the syllables ɛkst and ʃeɪndʒ.
        let ipa = try AmericanIPA("ˈɛkst.ʃeɪndʒ")
        let words = SpeechForm.words(of: ipa)
        #expect(words.count == 1)
        #expect(!words[0].contains("t\u{361}ʃ"))
        #expect(words[0].contains("t.ʃ"))
    }

    @Test
    internal func `REQ-SPK-1 a dot inside a syllable stays`() throws {
        // R4-36: t then ʃ, or d then ʒ, in one syllable would read as one phoneme; REQ-IPA-4's
        // dot keeps them apart, inside the onset or the coda.
        #expect(SpeechForm.words(of: try AmericanIPA("t.ʃɪp")) == ["t.ʃɪp"])
        // One syllable takes no mark (REQ-IPA-6).
        #expect(SpeechForm.words(of: try AmericanIPA("ˈmɛd.ʒ")) == ["mɛd.ʒ"])
        // *Deutsch*, one of the rebuilt dictionary's 23 such pronunciations.
        #expect(SpeechForm.words(of: try AmericanIPA("dɔɪt.ʃ")) == ["dɔ\u{361}ɪt.ʃ"])
    }

    @Test
    internal func `REQ-SPK-2 table 8.2 pairs the speech forms with the spelling`() throws {
        for row in Self.pairs {
            let parts = try Self.parts(row.word, row.ipa)
            #expect(parts.joined(separator: " ") == row.speech, "\(row.word)")
        }
    }

    @Test
    internal func `REQ-SPK-2 empty pieces are dropped`() throws {
        #expect(
            try Self.parts("Aix--en, Provence", "ˌeɪks ɑn pɹoʊˈvɑns")
                == ["Aix=ˌe\u{361}ɪks", "en=ɑn", "Provence=pɹo\u{361}ʊ.ˈvɑns"])
        #expect(
            try Self.parts("  Baton   Rouge ", "ˌbætən ˈɹuʒ") == ["Baton=ˌbæ.tən", "Rouge=ˈɹuʒ"])
    }

    @Test
    internal func `REQ-SPK-2 an apostrophe, a period, or a digit stays inside its word`() throws {
        #expect(try Self.parts("O'Brien", "oʊˈbɹaɪən") == ["O'Brien=o\u{361}ʊ.ˈbɹa\u{361}ɪ.ən"])
        #expect(
            try Self.parts("St. Louis", "ˌseɪnt ˈluɪs") == ["St.=ˌse\u{361}ɪnt", "Louis=ˈlu.ɪs"])
        #expect(try Self.parts("B-52", "ˌbi ˈfɪfti tu") == ["B-52=ˌbi ˈfɪf.ti tu"])
    }

    @Test
    internal func `REQ-SPK-2 more IPA words than spelling words go on the whole`() throws {
        #expect(try Self.parts("Peabody", "ˈpi ˌbɑdi") == ["Peabody=ˈpi ˌbɑ.di"])
    }

    @Test
    internal func `REQ-SPK-2 an empty spelling has no parts`() throws {
        #expect(try Self.parts("", "ˈpibədi").isEmpty)
    }
}
