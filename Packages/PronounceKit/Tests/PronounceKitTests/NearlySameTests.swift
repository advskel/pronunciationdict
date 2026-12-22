import PronounceKit
import Testing

/// Tests of pronunciations that are one way of saying a word (REQ-CAT-5, D-415).
internal struct NearlySameTests {
    @Test(arguments: [
        ("ˈpʌndɪt", "ˈpʌndət"), ("kəˈɹɪkjʊləm", "kəˈɹɪkjələm"), ("ˈɑfspɹɪŋ", "ˈɔfˌspɹɪŋ"),
        ("ˈdui", "ˈdjui"), ("ˈdaɪpɚ", "ˈdaɪəpɚ"), ("bɚˈlɪn", "bɝˈlɪn"),
        ("ˌhæləˈlujɑ", "ˌhæləˈlujə"),
        ("lɔ", "lɑ"), ("ˈhaʊs ˌbæk", "ˈhaʊsˌbæk"),
        // D-428: a glide that joins two vowels, and a stop between a nasal and a fricative.
        ("həˈwaɪi", "həˈwaɪji"), ("ˈnuɚk", "ˈnuwɚk"), ("tɔɹˈtiə", "tɔɹˈtijə"),
        ("ˈmɛmfɪs", "ˈmɛmpfəs"), ("ˈklɛmsən", "ˈklɛmpsən"), ("ˌsɪnsəˈnæti", "ˌsɪntsəˈnæti"),
    ])
    internal func `D-415 other weak vowels and secondary stress are nearly the same`(
        _ first: String, _ second: String
    ) throws {
        let (one, other) = (try AmericanIPA(first), try AmericanIPA(second))
        #expect(one.isNearlySame(as: other) && other.isNearlySame(as: one))
    }

    @Test(arguments: [
        ("ˈlɛdɪŋ", "ˈlidɪŋ"), ("kəˈlɛkt", "ˈkɑlɛkt"), ("ʃoʊz", "tʃoʊz"), ("ɹeɪˈɑl", "ˈɹiəl"),
        ("lid", "lɛd"), ("məˈʃɛti", "məˈtʃɛti"), ("ˈkɛɹoʊ", "ˈkaɪɹoʊ"), ("kɔɹ", "kɑɹ"),
        ("ˈkaɪzə", "ˈkaɪzɚ"), ("ˈkæmpəs", "ˈkæməs"), ("ˈleɪwə", "ˈleɪə"), ("jɛs", "ɛs"),
    ])
    internal func `D-415 another stressed vowel, consonant, or stress is another sound`(
        _ first: String, _ second: String
    ) throws {
        let (one, other) = (try AmericanIPA(first), try AmericanIPA(second))
        #expect(!one.isNearlySame(as: other) && !other.isNearlySame(as: one))
    }

    @Test
    internal func `D-428 on a card, nearly the same goes by syllables`() throws {
        let isNear = { (first: String, second: String) in
            try AmericanIPA(first).isNearlySameBySyllable(as: AmericanIPA(second))
        }
        #expect(try isNear("ˈɹɑli", "ˈɹɔli"))
        #expect(try isNear("zəˈpɑtə", "zɑˈpɑtə"))
        #expect(try isNear("ˈmæknəˌmɛɹə", "ˈmæknəmɛɹɑ"))
        #expect(try isNear("wɔʃ", "wɑʃ"))
        // Other weak diphthongs, other syllables, and another stressed vowel.
        #expect(try !isNear("ˈælaɪ", "ˈæli"))
        #expect(try !isNear("kɔɹ", "ˈkɔɹi"))
        #expect(try !isNear("ˈdaɪpɚ", "ˈdaɪəpɚ"))
        #expect(try !isNear("ˈlimə", "ˈlaɪmə"))
    }
}
