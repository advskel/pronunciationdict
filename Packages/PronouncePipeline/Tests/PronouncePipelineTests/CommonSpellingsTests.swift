import Testing

@testable import PronouncePipeline

/// Tests of how the word frequency list spells a word that has an accent somewhere (REQ-MRG-8,
/// P-MRG-4, D-508, D-512).
internal struct CommonSpellingsTests {
    /// The list: *café* as rare beside *cafe* as P-MRG-4 allows, and *façade* rarer.
    private static let common = CommonSpellings(
        words: ["cafe", "facade", "café", "façade", "Électricité", "électricite"],
        rarities: [100, 100, 160, 161, 200, 210]
    )

    @Test(arguments: [
        ("café", "cafe", true), ("façade", "facade", false),
        // Capitals say nothing, and the list lacks the other spelling, or this one.
        ("Café", "CAFE", true), ("électricité", "electricite", true), ("cafè", "cafe", false),
        // One that is more frequent than the other is so whatever the margin.
        ("cafe", "café", true),
    ])
    internal func `P-MRG-4 a spelling is common at most so much rarer than the other`(
        spelling: String, other: String, isCommon: Bool
    ) {
        let margin = PipelineConstants.accentMargin
        #expect(margin == 60)
        #expect(Self.common.has(spelling, beside: other, within: margin) == isCommon)
    }

    @Test
    internal func `REQ-MRG-8 the accented spellings of some letters come most frequent first`() {
        #expect(Self.common.accentedForms(of: "ELECTRICITE") == ["électricité", "électricite"])
        #expect(Self.common.accentedForms(of: "cafe") == ["café"])
        #expect(Self.common.accentedForms(of: "erdos").isEmpty)
    }
}
