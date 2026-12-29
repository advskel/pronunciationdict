import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of which drop rows wait for the finished entries (D-487, R8-24).
internal struct LateDropsEdgeTests {
    /// A row of the drop list.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - context: The context.
    /// - Returns: The row.
    private static func row(_ spelling: String, context: String) -> DropRow {
        DropRow(
            line: 2,
            spelling: spelling,
            kind: .name,
            context: context,
            language: .americanEnglish,
            ipa: "weɪ",
            source: PipelineConstants.misakiGold,
            reason: "letters",
            link: "link",
            checked: "2026-12-25"
        )
    }

    @Test
    internal func `D-487 only a row without a context waits for the finished entries`() {
        let names: Set<String> = ["wei"]
        #expect(LateDrops.isLate(Self.row("Wei", context: ""), names: names))
        #expect(!LateDrops.isLate(Self.row("Wei", context: "Wei County"), names: names))
        #expect(!LateDrops.isLate(Self.row("Smith", context: ""), names: names))
    }
}
