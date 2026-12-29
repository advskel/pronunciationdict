import Testing

@testable import PronounceKit

/// Tests of the edges of the names built from their words (REQ-WF-5, P-CONF-5, R8-24).
internal struct WordFormsEdgeTests {
    /// A name with one pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: The sound.
    ///   - confidence: Its confidence.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it is not valid.
    private static func name(_ spelling: String, _ ipa: String, _ confidence: Double) throws
        -> Entry
    {
        try Entry(
            spelling: spelling,
            kind: .name,
            pronunciations: [
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: [.wikipedia],
                    confidence: confidence)
            ])
    }

    @Test
    internal func `REQ-WF-5 a built name has the confidence of its weakest part, times 0.7`()
        throws
    {
        let built = try #require(
            WordForms.name(
                spelling: "Anna Lena",
                parts: [
                    .word(try Self.name("Anna", "ˈænə", 0.9)),
                    .word(try Self.name("Lena", "ˈlinə", 0.6)),
                ]))
        let confidence = try #require(built.pronunciations.first?.confidence)
        #expect(abs(confidence - 0.6 * KitConstants.compositionConfidence) < 1e-9)
        #expect(abs(confidence - 0.42) < 1e-9)
    }
}
