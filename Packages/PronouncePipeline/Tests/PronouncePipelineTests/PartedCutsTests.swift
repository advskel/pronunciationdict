import PronounceKit
import Testing

@testable import PronouncePipeline

/// The older form of a sound, by which the review's answers name it (D-492).
@Suite
internal struct PartedCutsTests {
    /// An entry of a name with one American sound.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: The sound.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it breaks a rule.
    private static func entry(_ spelling: String, _ ipa: String) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: .name,
            pronunciations: [
                Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: [PipelineConstants.wiktionary],
                    confidence: 0.9
                )
            ]
        )
    }

    @Test
    internal func `D-492 a sound whose mark moved goes to the review as it was and comes back`()
        throws
    {
        let dubois = try Self.entry("Dubois", "duˈbwɑ")
        let smith = try Self.entry("Smith", "smɪθ")
        var cuts = PartedCuts()
        let parted = cuts.parted([dubois, smith])
        #expect(parted.map { $0.pronunciations.map(\.ipa) } == [["dubˈwɑ"], ["smɪθ"]])
        #expect(cuts.restored(parted) == [dubois, smith])
    }

    @Test
    internal func `D-492 a sound that moved to another entry comes back too`() throws {
        var cuts = PartedCuts()
        _ = cuts.parted([try Self.entry("Dubois", "duˈbwɑ")])
        let moved = try Self.entry("DuBois", "dubˈwɑ")
        #expect(cuts.restored([moved]).first?.pronunciations.map(\.ipa) == ["duˈbwɑ"])
    }
}
