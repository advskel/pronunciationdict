import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the language's name on the label `original` (D-129).
internal struct LanguageNamesTests {
    @Test(arguments: [
        ("it", "Italian"), ("pl", "Polish"), ("pt-BR", "Portuguese"), ("zh-Hant", "Chinese"),
        ("xyz", "xyz"), ("zh-yue", "Cantonese"), ("zh-yue-HK", "Cantonese"), ("yue", "Cantonese"),
        ("ar-arz", "Egyptian Arabic"), ("pro", "Old Provençal"), ("gem-pro", "gem-pro"),
        ("cel-pro", "cel-pro"),
    ])
    internal func `D-129 a language is named in English without region or script (R1-30)`(
        _ code: String, _ name: String
    ) throws {
        let language = try #require(LanguageTag(code))
        #expect(LanguageNames.englishName(of: language) == name)
    }
}
