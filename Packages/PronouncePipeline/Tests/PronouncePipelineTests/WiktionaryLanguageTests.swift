import Testing

@testable import PronouncePipeline

/// Tests of how Wiktionary's language codes become BCP 47 codes (D-219, P-SRC-1).
internal struct WiktionaryLanguageTests {
    @Test
    internal func `D-219 a code in P-SRC-1's table is looked up and stored under its BCP 47 code`()
    {
        #expect(WiktionaryLanguage.lookups(of: "cmn") == ["cmn", "zh"])
        #expect(WiktionaryLanguage.standard("cmn") == "zh")
        #expect(WiktionaryLanguage.standard("nan-hbl") == "nan")
        #expect(WiktionaryLanguage.lookups(of: "cmn-pinyin") == ["cmn-pinyin", "cmn", "zh"])
        #expect(WiktionaryLanguage.lookups(of: "la-new") == ["la-new", "la"])
    }

    @Test
    internal func `D-219 a BCP 47 code is kept as written`() {
        for code in ["fr", "grc", "pt-BR", "zh-Hant", "es-419", "sr-Latn-RS"] {
            #expect(WiktionaryLanguage.standard(code) == code)
        }
    }

    @Test
    internal func `D-219 a code of Wiktionary's own is refused`() {
        for code in ["zlw-opl", "azc-caz", "gem-pro", "cel-bry-pro", "NL.", "ru,uk", ""] {
            #expect(WiktionaryLanguage.standard(code) == nil)
        }
    }
}
