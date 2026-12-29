import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of which entries are the names from around the world (D-470, REQ-REV-17,
/// R8-24).
internal struct AddedNamesEdgeTests {
    /// A name with American sounds from some sources.
    ///
    /// - Parameter sounds: Each sound with its source.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func gonna(_ sounds: [(String, SourceCode)]) throws -> Entry {
        try Entry(
            spelling: "Gonna",
            kind: .name,
            pronunciations: sounds.map { ipa, source in
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: [source],
                    confidence: 0.9)
            })
    }

    @Test
    internal func `REQ-REV-17 an entry is a world name only when no source says it`() throws {
        let names = AddedNames(spellings: ["Gonna"])
        let only = try Self.gonna([("ˈɡɑnə", PipelineConstants.generated)])
        #expect(names.contains(only))
        let said = try Self.gonna([
            ("ˈɡɑnə", PipelineConstants.generated), ("ˈɡoʊnə", PipelineConstants.wiktionary),
        ])
        #expect(!names.contains(said))
        #expect(!AddedNames.empty.contains(only))
    }
}
