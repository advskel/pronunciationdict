import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of finding a Wiktionary entry's original-language pronunciation (D-472,
/// R8-24).
internal struct WiktionaryOriginalEdgeTests {
    @Test
    internal func `D-472 the spelling kept is the source word as its language writes it`() {
        let link = WiktionaryLink(language: "zh", word: "韋", romanizations: ["Wei"])
        let reading = WiktionaryReading(
            spelling: "Wei",
            kind: .name,
            partOfSpeech: "name",
            etymology: 1,
            pronunciations: [],
            link: link
        )
        let target = WiktionaryTarget(language: "zh", word: "韋")
        let outcome = WiktionaryOriginal.find(
            for: CollectedKey(spelling: "Wei", kind: .name),
            in: [reading],
            sources: [target: WiktionarySourceWord(ipa: "/weɪ˧˥/", romanizations: ["Wei"])]
        )
        guard case .found(_, let language, let spelling) = outcome else {
            Issue.record("no original found: \(outcome)")
            return
        }
        #expect(language.code == "zh")
        #expect(spelling == NativeSpelling("韦", traditional: "韋"))
    }
}
