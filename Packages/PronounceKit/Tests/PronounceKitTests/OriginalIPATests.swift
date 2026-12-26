import Foundation
import Testing

@testable import PronounceKit

/// Tests of the check for original-language IPA (`03` §6).
internal struct OriginalIPATests {
    /// The chart's letters outside the IPA Extensions block, written out here (R1-61).
    private static let letters = "abcdefghijklmnopqrstuvwxyzæçðøħŋœǀǁǂǃβθχⱱ"

    /// The chart's letters in the IPA Extensions block: its consonants, then its vowels.
    private static let extensionLetters =
        "ʈɖɟɡɢʔɱɳɲɴʙʀɾɽɸʃʒʂʐʝɣʁʕɦɬɮʋɹɻɰɭʎʟʘɓɗʄɠʛʍɥʜʢʡɕʑɺɧɫ" + "ɨʉɯɪʏʊɘɵɤəɛɜɞʌɔɐɶɑɒɚɝ"

    /// The chart's marks that stand on their own, written out here (R1-61).
    private static let marks = "ʰʱʲʷˠˤˀⁿˡʼˈˌːˑ˞˥˦˧˨˩ꜛꜜ↗↘.‿"

    /// The chart's combining diacritics, with its tone marks and the tie bars (R1-61).
    private static let diacritics: [Unicode.Scalar] = [
        "\u{0325}", "\u{030A}", "\u{032C}", "\u{0339}", "\u{031C}", "\u{031F}", "\u{0320}",
        "\u{0308}", "\u{033D}", "\u{0329}", "\u{030D}", "\u{032F}", "\u{0311}", "\u{0324}",
        "\u{0330}", "\u{033C}", "\u{0334}", "\u{031D}", "\u{031E}", "\u{0318}", "\u{0319}",
        "\u{032A}", "\u{033A}", "\u{033B}", "\u{0303}", "\u{031A}", "\u{030B}", "\u{0301}",
        "\u{0304}", "\u{0300}", "\u{030F}", "\u{030C}", "\u{0302}", "\u{0306}", "\u{0361}",
        "\u{035C}", "\u{1DC4}", "\u{1DC5}", "\u{1DC8}",
    ]

    /// The error that checking a string throws.
    ///
    /// - Parameter text: The string.
    /// - Returns: The error, or nil when the string passes.
    private static func error(_ text: String) -> OriginalIPAError? {
        do {
            _ = try OriginalIPA(text)
            return nil
        } catch {
            return error
        }
    }

    /// The code points of a string, so that normal forms are told apart: Swift's `==` calls a
    /// decomposed string equal to its NFC form (R1-60).
    ///
    /// - Parameter text: A string.
    /// - Returns: Its Unicode scalars' values.
    private static func codePoints(_ text: String) -> [UInt32] {
        text.unicodeScalars.map(\.value)
    }

    @Test
    internal func `REQ-IPA-9 a source's string is kept as given`() throws {
        // Each is in NFC already, so nothing may change, scalar for scalar (R1-60).
        for text in [
            "vɛʁsɑj", "la ˈxoʝa", "batɔ̃ ʁuʒ", "ˈʃpɛːtsl̩", "ʁɑ̃.de.vu", "t͡ɕʰi˥˩", "ŋwiən˦ˀ˥",
        ] {
            #expect(
                Self.codePoints(text) == Self.codePoints(text.precomposedStringWithCanonicalMapping)
            )
            let ipa = try OriginalIPA(text)
            #expect(Self.codePoints(ipa.text) == Self.codePoints(text))
            #expect(ipa.description == ipa.text)
        }
    }

    @Test
    internal func `REQ-IPA-9 the string is stored in Unicode NFC`() throws {
        // e + U+0301 is stored as U+00E9; compared by code point (R1-60).
        #expect(Self.codePoints(try OriginalIPA("e\u{0301}te").text) == [0xE9, 0x74, 0x65])
        #expect(Self.codePoints(try OriginalIPA("\u{00E9}te").text) == [0xE9, 0x74, 0x65])
        // Marks are put in canonical order, and what cannot be composed stays apart.
        #expect(Self.codePoints(try OriginalIPA("a\u{0303}\u{0325}").text) == [0x1E01, 0x0303])
        #expect(Self.codePoints(try OriginalIPA("ɑ\u{0303}").text) == [0x0251, 0x0303])
    }

    @Test
    internal func `REQ-IPA-9 ç is a letter of the chart (R1-56)`() throws {
        for text in ["ɪç", "ˈmʏnçn̩", "ˈtsyːʁɪç", "ʁaɪ̯ç", "çi", "ç"] {
            #expect(Self.error(text) == nil, "\(text)")
        }
        // Typed as c and a combining cedilla, it is stored as the one letter.
        #expect(Self.codePoints(try OriginalIPA("c\u{0327}i").text) == [0xE7, 0x69])
        // With a second mark, composed or not: ç with an acute is U+1E09.
        #expect(Self.error("\u{1E09}") == nil)
        #expect(Self.error("c\u{0327}\u{0301}") == nil)
        #expect(Self.error("ç\u{0325}") == nil)
        // A cedilla on any other letter is no letter of the chart, nor is one on a mark.
        #expect(Self.error("ş") == .disallowedSymbol("\u{0327}"))
        #expect(Self.error("a\u{0327}") == .disallowedSymbol("\u{0327}"))
        #expect(Self.error("cʰ\u{0327}") == .disallowedSymbol("\u{0327}"))
        #expect(Self.error("\u{0327}") == .disallowedSymbol("\u{0327}"))
    }

    @Test
    internal func `D-82 every letter of the chart passes (R1-61)`() {
        #expect(Self.letters.unicodeScalars.count == 41)
        for letter in Self.letters + Self.extensionLetters {
            #expect(Self.error(String(letter)) == nil, "\(letter)")
        }
    }

    @Test
    internal func `D-82 every mark and diacritic of the chart passes after a letter (R1-61)`() {
        #expect(Self.marks.unicodeScalars.count == 26)
        for mark in Self.marks {
            #expect(Self.error("a\(mark)") == nil, "\(mark)")
        }
        #expect(Self.diacritics.count == 39)
        for diacritic in Self.diacritics {
            let name = String(diacritic.value, radix: 16)
            #expect(Self.error("a" + String(diacritic)) == nil, "U+\(name)")
        }
    }

    @Test
    internal func `D-82 the chart's contour tone marks pass (R1-59)`() {
        // High rising, low rising, and rising-falling.
        for text in ["a\u{1DC4}", "a\u{1DC5}", "a\u{1DC8}"] {
            #expect(Self.error(text) == nil)
        }
        // Their neighbors in the block are not on the chart.
        #expect(Self.error("a\u{1DC6}") == .disallowedSymbol("\u{1DC6}"))
    }

    @Test
    internal func `D-82 any other character rejects the string and is named`() {
        #expect(Self.error("/vɛʁsɑj/") == .disallowedSymbol("/"))
        #expect(Self.error("[la]") == .disallowedSymbol("["))
        #expect(Self.error("ʈʂʊŋ⁵⁵") == .disallowedSymbol("⁵"))
        #expect(Self.error("Paris") == .disallowedSymbol("P"))
        #expect(Self.error("pa, ri") == .disallowedSymbol(","))
        #expect(Self.error("a\u{00A0}b") == .disallowedSymbol("\u{00A0}"))
        #expect(Self.error("a:") == .disallowedSymbol(":"))
        #expect(Self.error("aˢ") == .disallowedSymbol("ˢ"))
    }

    @Test
    internal func `D-82 one space parts the words`() {
        #expect(Self.error(" la") == .misplacedSpace)
        #expect(Self.error("la ") == .misplacedSpace)
        #expect(Self.error("la  xoʝa") == .misplacedSpace)
        #expect(Self.error("la xoʝa") == nil)
    }

    @Test
    internal func `D-82 a mark on a space does not hide the space (R1-59)`() {
        // A combining mark joins the space before it into one character.
        #expect(Self.error(" \u{0303}a") == .misplacedSpace)
        #expect(Self.error("a  \u{0303}b") == .misplacedSpace)
        #expect(Self.error("a \u{0303}") == .wordWithoutLetter)
    }

    @Test
    internal func `D-82 a word of marks only is refused (R1-59)`() {
        #expect(Self.error("a ˈ") == .wordWithoutLetter)
        #expect(Self.error("ˈ a") == .wordWithoutLetter)
        #expect(Self.error("a ː b") == .wordWithoutLetter)
        #expect(Self.error(". a") == .wordWithoutLetter)
        // A mark before or after the letters of its own word is fine.
        #expect(Self.error("la ˈxoʝa") == nil)
        #expect(Self.error("ˈa.") == nil)
    }

    @Test
    internal func `D-82 an empty string or one with no letter is rejected`() {
        #expect(Self.error("") == .empty)
        #expect(Self.error(" ") == .empty)
        #expect(Self.error("ˈː") == .empty)
    }

    @Test
    internal func `P-ENT-6 at most 64 characters, a letter with its marks counting once`() {
        // The limit is written out here, not read from the constants (R1-61).
        #expect(Self.error(String(repeating: "a", count: 63)) == nil)
        #expect(Self.error(String(repeating: "a", count: 64)) == nil)
        #expect(Self.error(String(repeating: "a", count: 65)) == .tooLong(65))
        // ɑ̃ is two code points but one character (D-83), composed or not.
        #expect(Self.error(String(repeating: "ɑ̃", count: 64)) == nil)
        #expect(Self.error(String(repeating: "ɑ̃", count: 65)) == .tooLong(65))
        #expect(Self.error(String(repeating: "e\u{0301}", count: 64)) == nil)
        #expect(Self.error(String(repeating: "e\u{0301}", count: 65)) == .tooLong(65))
        // Spaces count.
        let words = Array(repeating: "la", count: 22).joined(separator: " ")
        #expect(words.count == 65)
        #expect(Self.error(words) == .tooLong(65))
    }

    @Test(arguments: Array("ʦʧʨʣʤʥʩʪʫʬʭɩɷʇʗʖʞɿʅʮʯʆʓɼʠʚ"))
    internal func `D-151 a letter the current chart has withdrawn is refused`(_ letter: Character) {
        #expect(Self.error("a\(letter)") == .disallowedSymbol(String(letter)))
    }

    @Test
    internal func `D-151 the breaks are refused`() {
        #expect(Self.error("pa | ri") == .disallowedSymbol("|"))
        #expect(Self.error("pa‖ri") == .disallowedSymbol("‖"))
        // The linking mark stays.
        #expect(Self.error("pa‿ri") == nil)
    }

    @Test
    internal func `D-151 a spacing mark counts as a character of its own toward P-ENT-6`() {
        #expect(Self.error(String(repeating: "tʰ", count: 32)) == nil)
        #expect(Self.error(String(repeating: "tʰ", count: 32) + "a") == .tooLong(65))
        #expect(Self.error(String(repeating: "aː", count: 33)) == .tooLong(66))
    }

    @Test
    internal func `D-151 ç is a letter of the current chart`() throws {
        #expect(try OriginalIPA("ç").text == "ç")
        #expect(try OriginalIPA("ˈɪç").text == "ˈɪç")
    }
}
