import Foundation
import Testing

@testable import PronounceKit

/// Tests of the check for original-language IPA (`03` §6).
internal struct OriginalIPATests {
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

    @Test
    internal func `REQ-IPA-9 a source's string is kept as given`() throws {
        for text in ["vɛʁsɑj", "la ˈxoʝa", "batɔ̃ ʁuʒ", "ˈʃpɛːtsl̩", "ʁɑ̃.de.vu", "t͡ɕʰi˥˩"] {
            let ipa = try OriginalIPA(text)
            #expect(ipa.text == text.precomposedStringWithCanonicalMapping)
            #expect(ipa.description == ipa.text)
        }
    }

    @Test
    internal func `REQ-IPA-9 the string is stored in Unicode NFC`() throws {
        let decomposed = "e\u{0301}te"
        #expect(try OriginalIPA(decomposed).text == "\u{00E9}te")
        #expect(try OriginalIPA("\u{00E9}te").text == "\u{00E9}te")
    }

    @Test
    internal func `D-82 any other character rejects the string and is named`() {
        #expect(Self.error("/vɛʁsɑj/") == .disallowedSymbol("/"))
        #expect(Self.error("[la]") == .disallowedSymbol("["))
        #expect(Self.error("ʈʂʊŋ⁵⁵") == .disallowedSymbol("⁵"))
        #expect(Self.error("Paris") == .disallowedSymbol("P"))
        #expect(Self.error("pa, ri") == .disallowedSymbol(","))
    }

    @Test
    internal func `D-82 one space parts the words`() {
        #expect(Self.error(" la") == .misplacedSpace)
        #expect(Self.error("la ") == .misplacedSpace)
        #expect(Self.error("la  xoʝa") == .misplacedSpace)
    }

    @Test
    internal func `D-82 an empty string or one with no letter is rejected`() {
        #expect(Self.error("") == .empty)
        #expect(Self.error(" ") == .empty)
        #expect(Self.error("ˈː") == .empty)
    }

    @Test
    internal func `P-ENT-6 at most 64 characters, a letter with its marks counting once`() {
        let limit = KitConstants.longestOriginalIPA
        #expect(Self.error(String(repeating: "a", count: limit - 1)) == nil)
        #expect(Self.error(String(repeating: "a", count: limit)) == nil)
        #expect(Self.error(String(repeating: "a", count: limit + 1)) == .tooLong(limit + 1))
        // ɑ̃ is two code points but one character (D-83).
        #expect(Self.error(String(repeating: "ɑ̃", count: limit)) == nil)
    }
}
