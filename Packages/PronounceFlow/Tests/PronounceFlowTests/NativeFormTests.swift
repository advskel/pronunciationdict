import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the forms of a card's native line, which a language's pronunciations make: what each
/// shows, and what it leaves out as said already (REQ-UI-11, D-472, D-521).
internal struct NativeFormTests {
    /// A confidence for made pronunciations; the cards never show it (D-36).
    private static let confidence = 0.9

    /// How Serbo-Croatian says *Alajbegović*, the Latin and the Cyrillic spelling alike.
    private static let alajbegovic = "ǎlaːjbeɡoʋit͡ɕ"

    /// *Alajbegović* said without the tone of its first vowel, another sound than the first.
    private static let otherAlajbegovic = "alaːjbeɡoʋit͡ɕ"

    /// How French says *Angélique*.
    private static let angelique = "ɑ̃.ʒe.lik"

    /// How Japanese says *Abe*, written 安倍 and 安部.
    private static let abe = "a̠be̞"

    /// Makes an original-language pronunciation, as the dictionary has it.
    ///
    /// - Parameters:
    ///   - language: The language's code.
    ///   - written: The native spelling, or nil.
    ///   - ipa: The sound, or empty.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it breaks a rule, or an error if the code is not a language tag.
    private static func original(_ language: String, _ written: String?, _ ipa: String) throws
        -> Pronunciation
    {
        try Pronunciation(
            ipa: ipa,
            language: try #require(LanguageTag(language)),
            label: .original,
            sources: [SourceCode(rawValue: "wikidata")],
            confidence: confidence,
            written: written.map { NativeSpelling($0) }
        )
    }

    @Test
    internal func `REQ-UI-11 a sound without a spelling is left out where a spelled form has it`()
        throws
    {
        // D-521: Alajbegović's Latin form has nothing to show but the sound, which the Cyrillic
        // form has with its spelling; the entry may give either order, and its Latin spelling
        // may be written out or missing.
        let cyrillic = try Self.original("sh", "Алајбеговић", Self.alajbegovic)
        let latin = try Self.original("sh", "Alajbegović", Self.alajbegovic)
        let bare = try Self.original("sh", nil, Self.alajbegovic)
        let said = [NativeForm(spelling: NativeSpelling("Алајбеговић"), ipa: Self.alajbegovic)]
        for pronunciations in [[latin, cyrillic], [cyrillic, latin], [bare, cyrillic]] {
            #expect(
                NativeForm.forms(of: pronunciations, besides: "Alajbegović") == said,
                "\(pronunciations.map(\.ipa))")
        }
        // With no spelled form to say it, the sound alone stays, once.
        #expect(
            NativeForm.forms(of: [latin, bare], besides: "Alajbegović")
                == [NativeForm(spelling: nil, ipa: Self.alajbegovic)])
    }

    @Test
    internal func `REQ-UI-11 two spellings that differ in capitals alone and sound alike are one`()
        throws
    {
        // D-521: Angélique and angélique, said alike: the first stays, whichever it is.
        let capital = try Self.original("fr", "Angélique", Self.angelique)
        let small = try Self.original("fr", "angélique", Self.angelique)
        let first = NativeForm.forms(of: [capital, small], besides: "Angelique")
        #expect(first.map { $0.spelling?.text } == ["Angélique"])
        #expect(first.map(\.ipa) == [Self.angelique])
        let second = NativeForm.forms(of: [small, capital], besides: "Angelique")
        #expect(second.map { $0.spelling?.text } == ["angélique"])
        // Said differently, they are two forms; so are two that differ in more than capitals.
        let other = try Self.original("fr", "angélique", "ɑ̃ʒelik")
        #expect(NativeForm.forms(of: [capital, other], besides: "Angelika").count == 2)
        let accent = try Self.original("fr", "Angelique", Self.angelique)
        #expect(NativeForm.forms(of: [capital, accent], besides: "Angelika").count == 2)
        // Without a sound each, two spellings in other capitals are one too.
        let capitalAlone = try Self.original("fr", "Angélique", "")
        let smallAlone = try Self.original("fr", "angélique", "")
        let alone = NativeForm.forms(of: [capitalAlone, smallAlone], besides: "Angelique")
        #expect(alone.map { $0.spelling?.text } == ["Angélique"])
    }

    @Test
    internal func `REQ-UI-11 a sound of its own stays, and so do two spellings that sound alike`()
        throws
    {
        // The card's own spelling is said as its form says it, when nothing else gives that sound.
        let own = try Self.original("sk", "Strapáč", "strapaːt͡ʃ")
        #expect(
            NativeForm.forms(of: [own], besides: "Strapáč")
                == [NativeForm(spelling: nil, ipa: "strapaːt͡ʃ")])
        // Beside a spelled form of another sound it stays as well, before it.
        let bare = try Self.original("sh", nil, Self.alajbegovic)
        let cyrillic = try Self.original("sh", "Алајбеговић", Self.otherAlajbegovic)
        let both = NativeForm.forms(of: [bare, cyrillic], besides: "Alajbegović")
        #expect(both.map(\.ipa) == [Self.alajbegovic, Self.otherAlajbegovic])
        #expect(both.map { $0.spelling?.text } == [nil, "Алајбеговић"])
        // Two different spellings with one sound are both said (安倍, 安部), and a spelling
        // with no sound stays before them.
        let japanese = NativeForm.forms(
            of: [
                try Self.original("ja", "阿部", ""),
                try Self.original("ja", "安倍", Self.abe),
                try Self.original("ja", "安部", Self.abe),
            ],
            besides: "Abe")
        #expect(japanese.map { $0.spelling?.text } == ["阿部", "安倍", "安部"])
        #expect(japanese.map(\.ipa) == ["", Self.abe, Self.abe])
    }

    @Test
    internal func `REQ-UI-11 a form that says nothing is left out`() throws {
        #expect(NativeForm.forms(of: [], besides: "Abe").isEmpty)
        // Its spelling is the card's in other capitals, and no sound is known.
        let nothing = try Self.original("pl", "kowalczyk", "")
        #expect(NativeForm.forms(of: [nothing], besides: "Kowalczyk").isEmpty)
        // The same sound twice, with no spelling, is one.
        let bare = try Self.original("pl", nil, "kɔˈval.t͡ʂɘk")
        #expect(NativeForm.forms(of: [bare, bare], besides: "Kowalczyk").count == 1)
    }
}
