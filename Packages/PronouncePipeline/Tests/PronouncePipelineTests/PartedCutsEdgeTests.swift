import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of the older form of a sound (REQ-REV-5, D-492, R8-24).
internal struct PartedCutsEdgeTests {
    @Test
    internal func `D-492 a sound that keeps its vowels before r is parted in that form`() throws {
        let sound = try Pronunciation(
            ipa: "boʊˈɹweɪ",
            language: .americanEnglish,
            label: .local,
            sources: [PipelineConstants.wiktionary],
            confidence: 0.9
        )
        let entry = try Entry(spelling: "Borway", kind: .name, pronunciations: [sound])
        var cuts = PartedCuts()
        // Its label keeps ɔɹ out of the pair: the vowel before r stays as it is.
        #expect(cuts.parted([entry]).map { $0.pronunciations.map(\.ipa) } == [["boʊɹˈweɪ"]])
        #expect(cuts.restored(cuts.parted([entry])) == [entry])
    }
}
