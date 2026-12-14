import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of deciding word or name for sources without capitals (REQ-IMP-5, D-108, D-114).
internal struct WordOrNameTests {
    @Test
    internal func `REQ-IMP-5 polish and Polish each keep their own pronunciation`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "polish", ["ˈpɑlɪʃ"]),
            try MergeFixture.name("misaki_gold", "Polish", ["ˈpoʊlɪʃ"]),
            try MergeFixture.word(
                "cmudict", "polish", ["ˈpɑlɪʃ", "ˈpoʊlɪʃ", "ˈpɑləʃ", "ˈpoʊləs"]),
        ])
        let word = try #require(MergeFixture.entry(result, "polish", .word))
        #expect(word.pronunciations.map(\.ipa) == ["ˈpɑlɪʃ", "ˈpoʊləs"])
        #expect(word.pronunciations[0].sources.map(\.rawValue) == ["misaki_gold", "cmudict"])
        let name = try #require(MergeFixture.entry(result, "Polish", .name))
        #expect(name.pronunciations.map(\.ipa) == ["ˈpoʊlɪʃ"])
    }

    @Test
    internal func `REQ-IMP-5 a name when case-aware sources have only the name`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("misaki_gold", "Abel", ["ˈeɪbəl"]),
            try MergeFixture.word("misaki_silver", "abel", ["ˈeɪbəl"]),
            try MergeFixture.word("misaki_gold", "rivers", ["ˈɹɪvɚz"]),
            try MergeFixture.word("cmudict", "rivers", ["ˈɹɪvɚz"]),
            try MergeFixture.word("cmudict", "mary", ["ˈmɛɹi"]),
        ])
        #expect(result.entries.map(\.entry.spelling) == ["rivers", "Abel", "Mary"])
        #expect(MergeFixture.entry(result, "Mary", .name)?.detail == "given name")
    }

    @Test
    internal func `D-114 AmEPD's name marks decide only AmEPD's rows`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("amepd", "cleese", ["kliz"]),
            try MergeFixture.word("cmudict", "cleese", ["kliz"]),
            try MergeFixture.name("amepd", "peabody", ["ˈpiˌbɑdi"]),
            try MergeFixture.word("misaki_gold", "peabody", ["ˈpibədi"]),
            try MergeFixture.word("cmudict", "peabody", ["ˈpiˌbɑdi", "ˈpibədi", "ˈpeɪbɑdi"]),
        ])
        #expect(MergeFixture.entry(result, "cleese", .word) != nil)
        #expect(MergeFixture.entry(result, "Cleese", .name) != nil)
        let name = try #require(MergeFixture.entry(result, "Peabody", .name))
        #expect(name.pronunciations[0].sources.map(\.rawValue) == ["amepd", "cmudict"])
        #expect(name.detail == "surname")
        let word = try #require(MergeFixture.entry(result, "peabody", .word))
        #expect(word.pronunciations.map(\.ipa) == ["ˈpibədi", "ˈpeɪbɑdi"])
    }

    @Test
    internal func `D-108 a possessive in a name list stays a word`() throws {
        let result = try MergeFixture.merge([try MergeFixture.word("cmudict", "all's", ["ɔlz"])])
        #expect(MergeFixture.entry(result, "all's", .word) != nil)
    }
}
