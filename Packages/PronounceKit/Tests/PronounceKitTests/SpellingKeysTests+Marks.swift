import Testing

@testable import PronounceKit

/// Tests of a spelling without the marks of stress or of tone (REQ-MRG-8, REQ-MRG-13, D-512,
/// D-521).
extension SpellingKeysTests {
    /// A text's scalars, which tell the precomposed form from the decomposed one.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its scalars.
    private static func scalars(_ text: String) -> [Unicode.Scalar] {
        Array(text.unicodeScalars)
    }

    /// Whether a text is written as one scalar for each letter that has one, as a merge key is.
    ///
    /// - Parameters:
    ///   - result: The text.
    ///   - expected: What it is to be.
    /// - Returns: True when both are the same scalars, precomposed.
    private static func isPrecomposed(_ result: String, as expected: String) -> Bool {
        scalars(result) == scalars(expected.precomposedStringWithCanonicalMapping)
    }

    @Test(arguments: [
        ("Čajkóvskij", "Čajkovskij"), ("Tȕđman", "Tuđman"), ("Bogdán", "Bogdan"),
        ("Dvořák", "Dvořak"), ("Smith", "Smith"), ("", ""), ("Đ.", "Đ."), ("Tǘ", "Tü"),
    ])
    internal func `REQ-MRG-13 D-521 a romanization is written without its marks of stress`(
        spelling: String, plain: String
    ) {
        let result = SpellingKeys.withoutStress(spelling)
        #expect(result == plain)
        #expect(Self.isPrecomposed(result, as: plain))
    }

    @Test(arguments: ["\u{300}", "\u{301}", "\u{304}", "\u{306}", "\u{30F}", "\u{311}"])
    internal func `REQ-MRG-13 D-521 each mark of stress is taken off, apart or with its letter`(
        mark: String
    ) {
        #expect(SpellingKeys.withoutStress("a" + mark) == "a")
        #expect(SpellingKeys.withoutStress("Ta" + mark + "n") == "Tan")
        // Another mark on the same letter stays, as the one scalar its letter has: ü.
        #expect(Self.isPrecomposed(SpellingKeys.withoutStress("u\u{308}" + mark), as: "\u{FC}"))
        #expect(SpellingKeys.withoutStress("u" + mark + "\u{308}") == "\u{FC}")
    }

    @Test(arguments: [
        "\u{30C}", "\u{302}", "\u{303}", "\u{307}", "\u{308}", "\u{30A}", "\u{31B}", "\u{327}",
        "\u{328}",
    ])
    internal func `REQ-MRG-13 D-521 a mark that is no mark of stress is kept`(mark: String) {
        let text = "a" + mark
        #expect(Self.isPrecomposed(SpellingKeys.withoutStress(text), as: text))
        #expect(SpellingKeys.withoutStress(text) != "a")
    }

    @Test(arguments: ["Smith", "Wang Xiu", "O'Brien", "Zoë", "Muñoz", "Łukasz", "Møller", "Ayşe"])
    internal func `REQ-MRG-13 D-521 a spelling without marks of stress is left as it is`(
        spelling: String
    ) {
        #expect(SpellingKeys.withoutStress(spelling) == spelling)
        #expect(Self.isPrecomposed(SpellingKeys.withoutStress(spelling), as: spelling))
    }

    @Test(arguments: [
        ("Xiù", "Xiu"), ("Lǚ", "Lü"), ("Zhāng", "Zhang"), ("Wáng", "Wang"), ("Lǐ", "Li"),
        ("Zhào", "Zhao"), ("Lǖ", "Lü"), ("Lǘ", "Lü"), ("Lǜ", "Lü"), ("Nǚ Wā", "Nü Wa"),
        ("Wang", "Wang"), ("Lü", "Lü"), ("", ""), ("Čajkóvskij", "Cajkovskij"),
    ])
    internal func `REQ-MRG-8 D-512 a Chinese name is written without the marks of its tones`(
        spelling: String, plain: String
    ) {
        let result = SpellingKeys.withoutTones(spelling)
        #expect(result == plain)
        #expect(Self.isPrecomposed(result, as: plain))
    }

    @Test(arguments: ["\u{304}", "\u{301}", "\u{30C}", "\u{300}"])
    internal func `REQ-MRG-8 D-512 each mark of a tone is taken off, apart or with its letter`(
        mark: String
    ) {
        #expect(SpellingKeys.withoutTones("a" + mark) == "a")
        #expect(SpellingKeys.withoutTones("Xi" + mark) == "Xi")
        // The diaeresis of ü stays, as the one scalar its letter has.
        #expect(Self.isPrecomposed(SpellingKeys.withoutTones("u\u{308}" + mark), as: "\u{FC}"))
        #expect(SpellingKeys.withoutTones("u" + mark + "\u{308}") == "\u{FC}")
    }

    @Test(arguments: [
        "\u{306}", "\u{30F}", "\u{311}", "\u{302}", "\u{303}", "\u{307}", "\u{308}", "\u{30A}",
        "\u{31B}", "\u{327}", "\u{328}",
    ])
    internal func `REQ-MRG-8 D-512 a mark that is no mark of a tone is kept`(mark: String) {
        let text = "a" + mark
        #expect(Self.isPrecomposed(SpellingKeys.withoutTones(text), as: text))
        #expect(SpellingKeys.withoutTones(text) != "a")
    }

    @Test
    internal func `REQ-MRG-8 REQ-MRG-13 D-512 D-521 tone and stress marks are not the same`() {
        // The caron is a mark of tone and not of stress; the breve, one of stress and not of tone.
        #expect(SpellingKeys.withoutStress("Čajkóvskij") == "Čajkovskij")
        #expect(SpellingKeys.withoutTones("Čajkóvskij") == "Cajkovskij")
        #expect(SpellingKeys.withoutStress("ă") == "a")
        #expect(SpellingKeys.withoutTones("ă") == "ă")
        #expect(SpellingKeys.withoutStress("ǎ") == "ǎ")
        #expect(SpellingKeys.withoutTones("ǎ") == "a")
        // The macron, acute, and grave are both.
        for text in ["ā", "á", "à"] {
            #expect(SpellingKeys.withoutStress(text) == "a", "\(text)")
            #expect(SpellingKeys.withoutTones(text) == "a", "\(text)")
        }
    }

    @Test
    internal func `REQ-MRG-8 D-521 a library's ties are taken off, and no other mark`() {
        #expect(SpellingKeys.withoutTies("Li\u{FE20}u\u{FE21}ben") == "Liuben")
        #expect(SpellingKeys.withoutTies("I\u{361}Uliia") == "IUliia")
        #expect(SpellingKeys.withoutTies("Erdős") == "Erdős")
        #expect(SpellingKeys.withoutTies("Strapáč") == "Strapáč")
    }

    @Test(arguments: [
        ("Muñoz", "munoz", "Munoz"), ("Muñoz", "muñoz", "Muñoz"), ("pâté", "PATE", "pate"),
        // One accent in the text says that they were typed.
        ("résumé", "resumé", "résumé"), ("Erdos", "erdős", "Erdos"),
    ])
    internal func `REQ-FLOW-4 D-460 accents count only beside a text that has one`(
        spelling: String, text: String, compared: String
    ) {
        #expect(SpellingKeys.compared(spelling, with: text) == compared)
    }
}
