import Testing

@testable import PronounceKit

/// Tests of the language code (P-ENT-4, REQ-REC-3).
internal struct LanguageTagTests {
    @Test
    internal func `P-ENT-4 American English is en-US`() {
        #expect(LanguageTag.americanEnglish.code == "en-US")
        #expect(LanguageTag.americanEnglish.description == "en-US")
        #expect(LanguageTag.americanEnglish.isAmericanEnglish)
        #expect(LanguageTag("en-US") == .americanEnglish)
        #expect(LanguageTag("fr")?.isAmericanEnglish == false)
    }

    @Test(arguments: [
        "fr", "de-CH", "zh-Hans", "zh-Hant-TW", "es-419", "sr-Latn-RS", "de-CH-1901",
        "sl-rozaj-biske", "en-US-x-twain", "de-DE-u-co-phonebk", "zh-yue-HK", "haw", "en-GB",
        "nan-Hant",
    ])
    internal func `REQ-REC-3 a well-formed tag in canonical case is accepted`(_ code: String) {
        #expect(LanguageTag(code)?.code == code)
    }

    @Test(arguments: [
        "", "en-us", "EN-US", "fr-fr", "zh-hans", "e", "englishlanguage", "fr-", "-fr", "fr--CH",
        "fr CH", "fr_CH", "de-CH-19", "en-a", "en-x", "en-a-xy-x", "x-klingon", "en-US-x-",
        "en-u-a", "1234", "fr-1A", "zh-HANS", "de-CH-1901X",
    ])
    internal func `REQ-REC-3 a malformed tag or one in another case is rejected`(_ code: String) {
        #expect(LanguageTag(code) == nil)
    }

    @Test
    internal func `D-129 the language subtag leaves out script, region, and variant`() {
        #expect(LanguageTag("it")?.languageSubtag == "it")
        #expect(LanguageTag("pt-BR")?.languageSubtag == "pt")
        #expect(LanguageTag("zh-Hant-TW")?.languageSubtag == "zh")
        #expect(LanguageTag("haw")?.languageSubtag == "haw")
    }
}
