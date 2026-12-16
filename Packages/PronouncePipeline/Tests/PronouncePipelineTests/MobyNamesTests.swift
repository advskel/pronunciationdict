import PronounceKit
import Testing

/// Tests of Moby's names in the merge (D-180).
internal struct MobyNamesTests {
    @Test
    internal func `D-180 a Moby name stays one only when a Census list has it`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("moby", "Jordan", ["ˈdʒɔɹdən"]),
            try MergeFixture.name("moby", "Aachen", ["ˈɑkən"]),
        ])
        #expect(MergeFixture.entry(result, "Jordan", .name) != nil)
        #expect(MergeFixture.entry(result, "Aachen", .word) != nil)
        #expect(MergeFixture.entry(result, "Aachen", .name) == nil)
    }
}
