import PronounceKit
import Testing

/// Tests of the merge's handling of the override list (REQ-MRG-3, P-CONF-1, REQ-UI-12).
internal struct MergerOverrideTests {
    @Test
    internal func `REQ-MRG-3 an override line outranks every source, however many agree`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.name("wikipedia", "Palmer", ["ˈpɑlmɚ"]),
            try MergeFixture.name("misaki_gold", "Palmer", ["ˈpɑlmɚ"]),
            try MergeFixture.name("cmudict", "Palmer", ["ˈpɑlmɚ"]),
            try MergeFixture.name("moby", "Palmer", ["ˈpɑlmɚ"]),
            try MergeFixture.name("override", "Palmer", ["ˈpɑmɚ"]),
        ])
        let palmer = try #require(MergeFixture.entry(result, "Palmer", .name))
        #expect(palmer.pronunciations.map(\.ipa) == ["ˈpɑmɚ", "ˈpɑlmɚ"])
        #expect(palmer.pronunciations.map(\.label) == [.common, .also])
        // P-CONF-1: the override list among the sources is enough for 1.00, and is what the
        // card's "Checked" mark reads (REQ-UI-12).
        #expect(palmer.pronunciations.map(\.confidence) == [1.00, 0.90])
        #expect(palmer.pronunciations[0].sources.map(\.rawValue) == ["override"])
    }
}
