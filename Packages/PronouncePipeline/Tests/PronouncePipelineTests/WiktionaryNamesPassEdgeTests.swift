import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the edges of how names of other languages are read from Wiktionary (D-475, R8-24).
internal struct WiktionaryNamesPassEdgeTests {
    /// The line of a name in the extract.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - ipa: Its transcriptions.
    /// - Returns: The line.
    private static func line(_ word: String, _ ipa: [String]) -> Data {
        let sounds = ipa.map { #"{"ipa": "\#($0)"}"# }.joined(separator: ", ")
        return Data(
            (#"{"word": "\#(word)", "pos": "name", "lang_code": "vi", "#
                + #""sounds": [\#(sounds)], "#
                + #""senses": [{"categories": ["Vietnamese surnames"], "glosses": ["a name"]}]}"#)
                .utf8)
    }

    @Test
    internal func `D-475 a later entry of the same form gives the sound an earlier one lacks`() {
        var pass = WiktionaryNamesPass()
        pass.read(Self.line("Nguyễn", []))
        pass.read(Self.line("Nguyễn", ["[ŋwiən˦ˀ˥]"]))
        // Once it has a sound, a later one does not change it.
        pass.read(Self.line("Nguyễn", ["[ŋwiəŋ˧˨]"]))
        let records = pass.records().records
        #expect(records.count == 1)
        #expect(records.first?.pronunciations.map(\.ipa) == ["ŋwiən˦ˀ˥"])
    }
}
