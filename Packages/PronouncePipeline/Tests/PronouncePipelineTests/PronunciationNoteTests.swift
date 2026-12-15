import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of a pronunciation's note (REQ-MRG-6, D-110).
internal struct PronunciationNoteTests {
    @Test
    internal func `D-110 parts of speech in P-ENT-3's order, then the usages`() {
        #expect(PronunciationNote.text(of: [.usage("metal"), .noun]) == "noun: metal")
        #expect(PronunciationNote.text(of: [.verb, .noun]) == "noun, verb")
        #expect(
            PronunciationNote.text(of: [.adjective, .usage("sound"), .noun])
                == "noun, adjective: sound")
        #expect(
            PronunciationNote.text(of: [
                .verb, .usage("nautical"), .noun, .usage("debut"), .usage("bend"),
            ]) == "noun, verb: bend, debut, nautical")
        #expect(PronunciationNote.text(of: [.usage("metal")]) == "metal")
        #expect(PronunciationNote.text(of: []) == nil)
    }

    @Test
    internal func `REQ-MRG-6 a tag given twice is written once, in any order (R1-47)`() {
        #expect(
            PronunciationNote.text(of: [.noun, .usage("metal"), .noun, .usage("metal")])
                == "noun: metal")
        // Two usages are the same only as exact text: a composed and a decomposed é are both
        // kept, in code-point order, whichever comes first.
        let composed = PronunciationTag.usage("caf\u{00E9}")
        let decomposed = PronunciationTag.usage("cafe\u{0301}")
        let both = PronunciationNote.distinct([composed, .verb, decomposed, composed])
        #expect(both == PronunciationNote.distinct([decomposed, composed, .verb]))
        #expect(both.count == 3)
        #expect(PronunciationNote.text(of: [composed, decomposed])?.unicodeScalars.count == 11)
        #expect(
            PronunciationNote.text(of: [decomposed, composed])?.unicodeScalars.elementsEqual(
                "cafe\u{0301}, caf\u{00E9}".unicodeScalars) == true)
    }
}
