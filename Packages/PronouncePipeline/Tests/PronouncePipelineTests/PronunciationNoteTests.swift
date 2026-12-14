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
}
