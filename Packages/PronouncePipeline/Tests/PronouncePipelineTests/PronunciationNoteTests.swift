import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of a pronunciation's note (REQ-MRG-6, D-110, D-147, D-229).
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

    @Test
    internal func `P-UI-3 when a sound is used is said in plain words, each once`() {
        let text = { (usages: [String]) in
            PronunciationNote.text(of: usages.map(PronunciationTag.usage))
        }
        #expect(text(["strong form"]) == "when stressed")
        #expect(text(["rhotic; weak form"]) == "when unstressed")
        #expect(text(["prevocalic", "weak form before vowels"]) == "before vowels")
        #expect(text(["weak form before consonants"]) == "before consonants")
        #expect(text(["rhotic"]) == nil)
        #expect(text(["inanimate; pipe"]) == "inanimate; pipe")
        #expect(
            PronunciationNote.text(of: [.determiner, .stressed, .usage("strong form")])
                == "determiner: when stressed")
        #expect(
            PronunciationNote.circumstances([
                .noun, .usage("metal"), .stressed, .usage("weak form"),
            ])
                == [.stressed, .usage("weak form")])
    }

    @Test
    internal func `D-229 a part of speech that every pronunciation carries is dropped`() throws {
        // Parts of speech tell pronunciations apart only when they differ.
        #expect(!PronunciationNote.partsOfSpeechTellApart([]))
        #expect(!PronunciationNote.partsOfSpeechTellApart([[.noun, .usage("metal")]]))
        #expect(!PronunciationNote.partsOfSpeechTellApart([[.verb], [.verb, .usage("hid")]]))
        #expect(!PronunciationNote.partsOfSpeechTellApart([[.noun, .verb], [.verb, .noun]]))
        #expect(!PronunciationNote.partsOfSpeechTellApart([[], [.usage("x")]]))
        #expect(PronunciationNote.partsOfSpeechTellApart([[.noun], [.verb]]))
        #expect(PronunciationNote.partsOfSpeechTellApart([[.noun, .verb], [.noun]]))
        #expect(PronunciationNote.partsOfSpeechTellApart([[.noun], []]))
        // Both pronunciations of secreted are verbs: the note says nothing, and is dropped.
        let secreted: [(String, [PronunciationTag])] = [
            ("sɪˈkɹitɪd", [.verb]), ("ˈsikɹətɪd", [.verb, .usage("hid")]),
        ]
        let result = try MergeFixture.merge([
            try MergeFixture.tagged("wiktionary", "secreted", secreted),
            try MergeFixture.tagged("wiktionary", "record", [("ˈɹɛkɚd", [.noun])]),
            try MergeFixture.tagged("wiktionary", "record", [("ɹɪˈkɔɹd", [.verb])]),
            // An original-language pronunciation carries no part of speech and does not count.
            try MergeFixture.borrowed(
                "wiktionary", "ballet", .word, ["bæˈleɪ"], original: ("fr", "ba.lɛ")),
            try MergeFixture.tagged(
                "amepd", "ballet", [("bæˈleɪ", [.noun]), ("ˈbæli", [.noun])]),
        ])
        let notes = { (spelling: String) in
            MergeFixture.entry(result, spelling, .word)?.pronunciations.map(\.note)
        }
        #expect(notes("secreted") == [nil, "hid"])
        #expect(notes("record") == ["verb", "noun"])
        #expect(notes("ballet") == [nil, nil, nil])
    }

    @Test
    internal func `REQ-MRG-6 a change of the review leaves no part of speech that tells nothing`()
        throws
    {
        #expect(PronunciationNote.settled(["noun, verb"]) == [nil])
        #expect(PronunciationNote.settled(["noun, verb: hid"]) == ["hid"])
        #expect(
            PronunciationNote.settled(["verb", "verb: when stressed"]) == [nil, "when stressed"])
        // What tells the sounds apart stays, and so does a text of a source with a comma or colon.
        #expect(PronunciationNote.settled(["noun", "verb"]) == ["noun", "verb"])
        #expect(PronunciationNote.settled([nil, "noun"]) == [nil, "noun"])
        #expect(
            PronunciationNote.settled(["said of coins, of metal"]) == ["said of coins, of metal"])
        #expect(
            PronunciationNote.settled(["in one sense: hid", nil]) == ["in one sense: hid", nil])
        #expect(PronunciationNote.settled([]).isEmpty)
        // *Overburden* loses a sound that two reviewers find wrong; the one left has no note.
        let word = try Entry(
            spelling: "overburden",
            kind: .word,
            pronunciations: try ["ˌoʊvɚˈbɝdən": "noun, verb", "ˌoʊˈvɚbɝdən": "verb"]
                .sorted { $0.value < $1.value }
                .map { said in
                    try Pronunciation(
                        ipa: said.key,
                        language: .americanEnglish,
                        label: .also,
                        sources: [SourceCode(rawValue: "moby")],
                        confidence: 1,
                        note: said.value)
                }
        )
        let left = try word.without("ˌoʊˈvɚbɝdən")
        #expect(left.pronunciations.map(\.note) == [nil])
        #expect(left.pronunciations.map(\.label) == [.common])
    }
}
