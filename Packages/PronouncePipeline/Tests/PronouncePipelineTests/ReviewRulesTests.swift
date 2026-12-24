import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what an accepted change does to an entry, and of what a doubtful sound's question is
/// about (REQ-REV-5, REQ-REV-12, REQ-REV-15).
internal struct ReviewRulesTests {
    /// A fix of the first entry's meaning.
    ///
    /// - Parameters:
    ///   - kind: The kind's code.
    ///   - detail: The description, if any.
    /// - Returns: The fix.
    private static func fix(_ kind: String, _ detail: String? = nil) -> ReviewFix {
        var fix = ReviewFix(of: 1)
        fix.kind = kind
        fix.detail = detail
        return fix
    }

    /// Makes a pronunciation that is one person's or one place's own.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - label: The label.
    ///   - note: The note.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError`.
    private static func sound(_ ipa: String, _ label: PronunciationLabel, note: String?) throws
        -> Pronunciation
    {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: label,
            sources: [SourceCode(rawValue: "wikipedia")],
            confidence: 1,
            note: note)
    }

    @Test
    internal func `REQ-REV-12 an added meaning keeps its place among other spellings`() throws {
        let zebra = try SpellingReviewFixture.entry("zebra", .word, [("ˈzibɹə", ["cmudict"])])
        let mora = try SpellingReviewFixture.entry(
            "mora", .word, [("ˈmɔɹə", ["cmudict"])], context: "", detail: "Unit of sound")
        let answer = try SpellingReviewFixture.accepted(to: [mora]) { _ in
            """
            "add": [{"kind": "name", "detail": "surname", "ipa": "ˈmɔɹə"}, \
            {"kind": "place", "detail": "Town in Spain", "ipa": "ˈmɔɹə"}]
            """
        }
        let outcome = SpellingReviewFixture.apply(
            [mora, zebra], answers: [answer], agreeing: true)
        #expect(
            outcome.entries.map { "\($0.spelling) \($0.kind.code)" } == [
                "mora word", "Mora name", "Mora place", "zebra word",
            ])
        #expect(outcome.counts.made == ["meanings added": 2])
    }

    @Test
    internal func `REQ-REV-12 a wrong only meaning gives way to the one that is added`() throws {
        // A spelling keeps its last meaning, so what is gone goes after what is added.
        let wrong = try SpellingReviewFixture.entry(
            "mora", .word, [("ˈmɔɹə", ["cmudict"])], context: "", detail: "A kind of fish")
        let answer = try SpellingReviewFixture.accepted(to: [wrong]) { _ in
            """
            "fix": [{"m": 1, "gone": true}], \
            "add": [{"kind": "place", "detail": "Town in Spain", "ipa": "ˈmɔɹə"}]
            """
        }
        let outcome = SpellingReviewFixture.apply([wrong], answers: [answer], agreeing: true)
        #expect(outcome.entries.map { "\($0.spelling) \($0.kind.code)" } == ["Mora place"])
        #expect(outcome.counts.impossible == 0)
    }

    @Test
    internal func `REQ-REV-12 a use that is another kind has no part of speech`() throws {
        let use = try SpellingReviewFixture.use(
            "polish", [("ˈpoʊlɪʃ", ["cmudict"])], detail: "of Poland", sense: [.adjective])
        let fixed = try use.with(Self.fix("language"), spelled: "Polish")
        #expect(fixed.kind == .language && fixed.sense.isEmpty && fixed.spelling == "Polish")
        // A better description alone leaves it.
        var detail = ReviewFix(of: 1)
        detail.detail = "from Poland"
        #expect(try use.with(detail, spelled: "polish").sense == [.adjective])
    }

    @Test
    internal func `D-406 a meaning that is a person keeps no description of the AI's`() throws {
        let given = { (detail: String) in
            try SpellingReviewFixture.entry(
                "Shakira", .word, [("ʃəˈkɪɹə", ["cmudict"])], context: "", detail: detail)
        }
        let person = Self.fix("person")
        #expect(
            try given("Colombian singer (AI)").with(person, spelled: "Shakira").detail == nil)
        // One that a source gives is no judgment of the AI's.
        #expect(
            try given("Colombian singer").with(person, spelled: "Shakira").detail
                == "Colombian singer")
    }

    @Test
    internal func `REQ-REV-12 what is no fiction has no series`() throws {
        let character = try SpellingReviewFixture.entry(
            "Sirius", .fiction, [("ˈsɪɹiəs", ["generated"])], context: "Harry Potter", detail: nil)
        #expect(try character.with(Self.fix("science"), spelled: "Sirius").context.isEmpty)
        var series = ReviewFix(of: 1)
        series.series = "Black Butler"
        let moved = try character.with(series, spelled: "Sirius")
        #expect(moved.kind == .fiction && moved.context == "Black Butler")
    }

    @Test
    internal func `REQ-REV-12 a sound from another meaning leaves behind whose it was`() throws {
        let place = try Entry(
            spelling: "Lancaster",
            kind: .place,
            pronunciations: [
                try Self.sound("ˈlæŋkəstɚ", .common, note: "elsewhere"),
                try Self.sound("ˈlɛŋkəstɚ", .local, note: "used by farmers"),
            ],
            context: "Lancaster, Pennsylvania"
        )
        let name = try SpellingReviewFixture.entry(
            "Lancaster", .name, [("ˈlænˌkæstɚ", ["cmudict"])])
        let taken = try name.leading(with: "ˈlɛŋkəstɚ", from: [place, name])
        #expect(taken.pronunciations.map(\.ipa) == ["ˈlɛŋkəstɚ", "ˈlænˌkæstɚ"])
        #expect(taken.pronunciations.map(\.label) == [.common, .also])
        #expect(taken.pronunciations.map(\.note) == [nil, nil])
        #expect(taken.pronunciations.first?.sources.map(\.rawValue) == ["wikipedia"])
        let common = try name.leading(with: "ˈlæŋkəstɚ", from: [place, name])
        #expect(common.pronunciations.map(\.note) == [nil, nil])
        // The place keeps its own as it is, wherever the reviewers put it.
        let own = try place.leading(with: "ˈlɛŋkəstɚ", from: [place, name])
        #expect(own.pronunciations.map(\.label) == [.local, .common])
        #expect(own.pronunciations.first?.note == "used by farmers")
    }

    @Test
    internal func `REQ-IPA-10 a local vowel before R is general in another meaning`() throws {
        // *Oregon* as people there say it keeps its vowel before the R; a name has General
        // American's.
        let place = try Entry(
            spelling: "Marion",
            kind: .place,
            pronunciations: [try Self.sound("ˈmæɹiən", .local, note: nil)],
            context: "Marion, Ohio"
        )
        let name = try SpellingReviewFixture.entry("Marion", .name, [("ˈmɑɹiən", ["cmudict"])])
        let taken = try name.leading(with: "ˈmæɹiən", from: [place, name])
        #expect(taken.pronunciations.map(\.ipa) == ["ˈmɛɹiən", "ˈmɑɹiən"])
        #expect(taken.pronunciations.map(\.label) == [.common, .also])
    }

    @Test
    internal func `REQ-MRG-5 a sound that two entries bring has the sources of both`() throws {
        let sound = { (source: String, label: PronunciationLabel) in
            try Pronunciation(
                ipa: "ˈniˌoʊs",
                language: .americanEnglish,
                label: label,
                sources: [SourceCode(rawValue: source)],
                confidence: PipelineConstants.agreementConfidence / 2)
        }
        let (sourced, answer) = (try sound("moby", .common), try sound("generated", .aiAnswer))
        // Whichever comes first, a source has it (P-ENT-2), and two families agree on it.
        for (first, second) in [(answer, sourced), (sourced, answer)] {
            let joined = try first.joined(with: second)
            #expect(joined.sources.map(\.rawValue) == ["moby", "generated"])
            #expect(joined.confidence == PipelineConstants.agreementConfidence)
            #expect(joined.label != .aiAnswer)
        }
        let alone = try answer.joined(with: answer)
        #expect(alone.label == .aiAnswer && alone.confidence == answer.confidence)
    }

    @Test
    internal func `REQ-REV-15 the right sound stands where the wrong one stood`() throws {
        let entry = try SpellingReviewFixture.entry(
            "data", .word, [("ˈdeɪtə", ["cmudict"]), ("ˈditə", ["moby"]), ("ˈdɑtə", ["amepd"])])
        let replaced = try entry.replacing("ˈditə", by: "ˈdætə", from: [entry])
        #expect(replaced.pronunciations.map(\.ipa) == ["ˈdeɪtə", "ˈdætə", "ˈdɑtə"])
        // One that the entry has already stands there only.
        let known = try entry.replacing("ˈditə", by: "ˈdɑtə", from: [entry])
        #expect(known.pronunciations.map(\.ipa) == ["ˈdeɪtə", "ˈdɑtə"])
    }

    @Test
    internal func `REQ-REV-15 a doubted sound is a question for each meaning that has it`() throws {
        let entries = [
            try SpellingReviewFixture.entry(
                "Lima", .name, [("ˈlimə", ["cmudict"]), ("ˈlɪmə", ["moby"])]),
            try SpellingReviewFixture.entry("Lima", .word, [("ˈlɪmə", ["moby"])]),
            try SpellingReviewFixture.entry(
                "Lima",
                .place,
                [("ˈlaɪmə", ["wikipedia"])],
                context: "Lima, Ohio",
                detail: nil),
        ]
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [try SpellingReviewFixture.doubt(["ˈlɪmə"], of: entries)])
        let questions = Dictionary(
            uniqueKeysWithValues: outcome.soundLines.map { ($0.question.about, $0.question) })
        #expect(Set(questions.keys) == ["Name", "Word"])
        // A meaning with sounds enough is asked about its own; one with none left, about all.
        #expect(Set(questions["Name"]?.sounds ?? []) == ["ˈlimə", "ˈlɪmə"])
        #expect(Set(questions["Word"]?.sounds ?? []) == ["ˈlimə", "ˈlɪmə", "ˈlaɪmə"])
        // Two meanings with the same sounds are still two questions.
        let twins = [
            try SpellingReviewFixture.entry("Lima", .name, [("ˈlɪmə", ["moby"])]),
            try SpellingReviewFixture.entry("Lima", .word, [("ˈlɪmə", ["moby"])]),
        ]
        let both = SpellingReviewFixture.apply(
            twins, answers: [try SpellingReviewFixture.doubt(["ˈlɪmə"], of: twins)])
        #expect(Set(both.soundLines.map(\.question.identity)).count == 2)
    }

    @Test
    internal func `REQ-REV-5 the fingerprint keeps the senses, and tells two alike apart`() throws {
        let use = { (sense: [PronunciationTag]) in
            try SpellingReviewFixture.use(
                "wind", [("wɪnd", ["cmudict"])], detail: nil, sense: sense)
        }
        let print = { (entries: [Entry]) in
            ReviewGroup(key: "wind", entries: entries).fingerprint
        }
        #expect(print([try use([.noun])]) != print([try use([.verb])]))
        // Where a description is all that tells two entries apart, it counts (D-458).
        let place = { (detail: String) in
            try SpellingReviewFixture.entry(
                "Wind", .place, [("wɪnd", ["cmudict"])], context: "", detail: detail)
        }
        let (ohio, texas, utah) = (try place("Ohio"), try place("Texas"), try place("Utah"))
        #expect(print([ohio, texas]) != print([ohio, utah]))
        #expect(print([ohio, texas]) == print([texas, ohio]))
        #expect(print([ohio]) == print([utah]))
        // Their places follow the descriptions, not today's order.
        let places = { (entries: [Entry]) in
            let group = ReviewGroup(key: "wind", entries: entries)
            return Dictionary(uniqueKeysWithValues: zip(entries.map(\.detail), group.places))
        }
        #expect(places([ohio, texas]) == places([texas, ohio]))
    }
}
