import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how the merge groups the pronunciations of one entry (REQ-MRG-2, D-215).
internal struct SoundGroupsTests {
    @Test
    internal func `D-215 the merge joins forms that differ in word spaces or in an extra primary`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "tag team", ["ˈtæɡ ˌtim"]),
            try MergeFixture.word("wiktionary", "tag team", ["ˈtæɡˌtim"]),
            // ˈtɛləpɔɹt and tɛləˈpɔɹt are not the same, but each is the same as ˈtɛləˈpɔɹt:
            // the entry joins all three, whatever order they come in.
            try MergeFixture.word("misaki_gold", "teleport", ["ˈtɛləpɔɹt"]),
            try MergeFixture.word("cmudict", "teleport", ["ˈtɛləˈpɔɹt"]),
            try MergeFixture.word("moby", "teleport", ["tɛləˈpɔɹt"]),
            try MergeFixture.word("misaki_gold", "CIA", ["ˌsiˌaɪˈeɪ"]),
            try MergeFixture.word("cmudict", "cia", ["ˈsiˈaɪˈeɪ"]),
            // A stress moved to another syllable keeps two forms apart.
            try MergeFixture.word("cmudict", "extract", ["ˈɛkˌstɹækt", "ɛkˈstɹækt"]),
        ]
        let result = try MergeFixture.merge(records)
        #expect(try MergeFixture.merge(records.reversed()) == result)
        let tagTeam = try #require(MergeFixture.entry(result, "tag team", .word))
        #expect(tagTeam.pronunciations.count == 1)
        #expect(tagTeam.pronunciations.first?.sources.count == 2)
        let teleport = try #require(MergeFixture.entry(result, "teleport", .word))
        #expect(teleport.pronunciations.count == 1)
        #expect(teleport.pronunciations.first?.sources.count == 3)
        let cia = try #require(MergeFixture.entry(result, "CIA", .word))
        #expect(cia.pronunciations.map(\.ipa) == ["ˌsi ˌaɪ ˈeɪ"])
        #expect(cia.pronunciations.first?.sources.count == 2)
        #expect(MergeFixture.entry(result, "extract", .word)?.pronunciations.count == 2)
    }

    @Test
    internal func `D-215 the groups link forms through each other, whatever their order`() throws {
        let forms = try ["ˈtɛləpɔɹt", "tɛləˈpɔɹt", "ˈtɛləˈpɔɹt", "ˈtɛləfoʊn"].map { text in
            PronunciationIdentity.american(try AmericanIPA(text))
        }
        let groups = SoundGroups(forms)
        #expect(Set(forms.prefix(3).map(groups.group)).count == 1)
        #expect(groups.group(of: forms[3]) != groups.group(of: forms[0]))
        let reversed = SoundGroups(forms.reversed())
        #expect(forms.allSatisfy { reversed.group(of: $0) == groups.group(of: $0) })
        // Taken alone, the two ends are not the same sound.
        #expect(!forms[0].isSameSound(as: forms[1]))
        #expect(PronunciationIdentity.shareSound([forms[0]], [forms[1], forms[2]]))
    }
}
