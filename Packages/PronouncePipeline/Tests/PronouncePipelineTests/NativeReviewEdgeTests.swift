import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of what the review of Wikidata's native spellings plants (REQ-REV-16,
/// R8-24).
internal struct NativeReviewEdgeTests {
    /// A name with an American sound and one native spelling that two sources give.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - written: Its Japanese spelling.
    /// - Returns: The entry.
    /// - Throws: An error for an entry that breaks a rule.
    private static func japanese(_ spelling: String, _ written: String) throws -> Entry {
        let native = try Pronunciation(
            ipa: "",
            language: try #require(LanguageTag("ja")),
            label: .original,
            sources: [PipelineConstants.wiktionary, PipelineConstants.wikidata],
            confidence: 0.5,
            reviewed: true,
            written: NativeSpelling(written)
        )
        let american = try Pronunciation(
            ipa: "tɛst",
            language: .americanEnglish,
            label: .american,
            sources: [PipelineConstants.voa],
            confidence: 0.5,
            reviewed: true
        )
        return try Entry(spelling: spelling, kind: .name, pronunciations: [american, native])
    }

    @Test
    internal func `REQ-REV-16 a control plants a spelling of another first letter only`() throws {
        // 佐藤 and 佐野 begin with one character: the planted spelling would be a near copy.
        let alike = try [Self.japanese("Sato", "佐藤"), Self.japanese("Sano", "佐野")]
        let none = NativeReview(entries: alike, answers: .empty, looks: .empty, popularity: [:])
        #expect(!none.controls.contains { $0.expected == [0] })
        #expect(none.controls.filter { $0.expected?.isEmpty == true }.count == 2)
        let apart = try [Self.japanese("Sato", "佐藤"), Self.japanese("Kimura", "木村")]
        let some = NativeReview(entries: apart, answers: .empty, looks: .empty, popularity: [:])
        #expect(some.controls.filter { $0.expected == [0] }.count == 2)
    }
}
