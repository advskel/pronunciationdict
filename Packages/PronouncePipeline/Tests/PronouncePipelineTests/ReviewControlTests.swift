import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the hidden lines of `order`, `say`, `looks`, and `sounds` (REQ-REV-11).
internal struct ReviewControlTests {
    /// What makes answers certain in these tests.
    ///
    /// - Returns: The facts, with *house* and *brown* as everyday words.
    /// - Throws: An error when the evaluation set cannot be read.
    private static func facts() throws -> ReviewFacts {
        ReviewFacts(
            names: MergeFixture.names,
            wordRanks: ["house": 200, "jordan": 900, "object": 900],
            placePopulations: [
                ExactText("Lima, Ohio"): 900_000, ExactText("Lima, Montana"): 200,
            ],
            evaluation: try EvaluationSet.read(root: EvaluationTests.repository)
        )
    }

    /// The hidden lines some spellings give.
    ///
    /// - Parameters:
    ///   - spellings: Each spelling's entries.
    ///   - popularity: Their popularity.
    /// - Returns: The lines.
    /// - Throws: An error when the evaluation set cannot be read.
    private static func controls(_ spellings: [[Entry]], popularity: Int = 100) throws
        -> ReviewControls
    {
        var candidates = ReviewControlCandidates(
            facts: try facts(),
            entries: [
                try SpellingReviewFixture.entry(
                    "Voss",
                    .place,
                    [("vɔs", ["wikipedia"])],
                    context: "Voss",
                    detail: "Village in Norway")
            ])
        for entries in spellings {
            candidates.consider(
                SpellingReviewFixture.spelling(
                    entries, popularity: popularity, definitions: .empty))
        }
        return candidates.picked()
    }

    /// The place *Wenatchee*, said as three source families say it.
    ///
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func wenatchee() throws -> Entry {
        try SpellingReviewFixture.entry(
            "Wenatchee",
            .place,
            [("wəˈnætʃi", ["wikipedia", "cmudict", "moby"])],
            context: "Wenatchee, Washington",
            detail: "City in Washington")
    }

    /// Whether an answer to a hidden line is right.
    ///
    /// - Parameters:
    ///   - json: The answer, without its number.
    ///   - line: The line.
    /// - Returns: True when it is right, false when it is wrong or fails.
    /// - Throws: An error for a line that is no answer.
    private static func isRight(_ json: String, for line: some ReviewLine) throws -> Bool {
        let answer = try SpellingReviewFixture.answer(#"{"n": 1, "# + json + "}")
        if let asked = line as? OrderLine, case .right = asked.verdict(on: answer) {
            return true
        }
        if let asked = line as? SayLine, case .right = asked.verdict(on: answer) {
            return true
        }
        return false
    }

    @Test
    internal func `REQ-REV-11 a planted kind or description must be flagged`() throws {
        let controls = try Self.controls([[try Self.wenatchee()]])
        let kind = try #require(controls.sayLines.first { $0.hiddenGroup == "kind" })
        #expect(kind.isHidden && !kind.line(number: 1).contains("| Place"))
        #expect(try Self.isRight(#""ipa": "wəˈnætʃi", "fix": {"kind": "place"}"#, for: kind))
        #expect(try Self.isRight(#""ipa": "wəˈnætʃi", "fix": {"gone": true}"#, for: kind))
        #expect(try !Self.isRight(#""ipa": "wəˈnætʃi""#, for: kind))
        let detail = try #require(controls.sayLines.first { $0.hiddenGroup == "detail" })
        #expect(detail.line(number: 1).hasSuffix("Village in Norway"))
        #expect(
            try Self.isRight(
                #""ipa": "wəˈnætʃi", "fix": {"detail": "City in Washington"}"#, for: detail))
        // The same facts make two lines of `looks`.
        #expect(Set(controls.lookLines.map(\.hiddenGroup)) == ["detail", "kind"])
    }

    @Test
    internal func `REQ-REV-11 an ordinary word is planted as a language, a rare one is not`() throws
    {
        let lettuce = try SpellingReviewFixture.entry(
            "lettuce", .word, [("ˈlɛtəs", ["misaki_gold", "cmudict", "moby"])])
        let lines = try Self.controls([[lettuce]]).sayLines.filter { $0.hiddenGroup == "kind" }
        #expect(lines.map { $0.line(number: 1) } == ["1 | lettuce | Language / People"])
        #expect(try Self.controls([[lettuce]], popularity: 5).sayLines.isEmpty)
    }

    @Test
    internal func `REQ-REV-11 a sound that source families settle must come close, unflagged`()
        throws
    {
        let controls = try Self.controls([[try Self.wenatchee()]])
        let line = try #require(controls.sayLines.first { $0.hiddenGroup == "settled" })
        #expect(try Self.isRight(#""ipa": "wəˈnætʃə""#, for: line))
        #expect(try !Self.isRight(#""ipa": "ˈwɛnəˌtʃi""#, for: line))
        #expect(try !Self.isRight(#""ipa": "wəˈnætʃi", "fix": {"kind": "name"}"#, for: line))
        #expect(try Self.isRight(#""add": []"#, for: line.showing(true)))
        // Not one that few know, nor one that a single source gives.
        let rare = try Self.controls([[try Self.wenatchee()]], popularity: 5)
        #expect(!rare.sayLines.contains { $0.hiddenGroup == "settled" })
    }

    @Test
    internal func `REQ-REV-11 a settled word stands beside the sound of one near it`() throws {
        let settled = ["misaki_gold", "cmudict", "moby"]
        let words = try [
            ("lantern", "ˈlæntɚn"), ("lanterns", "ˈlæntɚnz"), ("laptop", "ˈlæpˌtɑp"),
        ]
        .map { try SpellingReviewFixture.entry($0.0, .word, [($0.1, settled)]) }
        let either = try SpellingReviewFixture.entry(
            "either", .word, [("ˈiðɚ", settled), ("ˈaɪðɚ", settled)])
        // One source alone settles nothing, and a name lends no sound.
        let route = try SpellingReviewFixture.entry(
            "route", .word, [("ɹut", settled), ("ɹaʊt", ["moby"])])
        let lansing = try SpellingReviewFixture.entry("Lansing", .name, [("ˈlænsɪŋ", settled)])
        let known = [either, route, lansing] + words
        var candidates = ReviewControlCandidates(facts: try Self.facts(), entries: known)
        for entry in known {
            candidates.consider(SpellingReviewFixture.spelling([entry]))
        }
        candidates.consider(
            SpellingReviewFixture.spelling([words[0]], popularity: 5, definitions: .empty))
        let lines = candidates.picked().soundLines
        #expect(lines.map(\.subject) == ["lantern", "lanterns", "laptop", "either"])
        #expect(lines.map(\.hiddenGroup) == ["planted", "planted", "planted", "variants"])
        // *lanterns* is too near *lantern*, so the next word far enough lends its sound.
        #expect(lines.first?.question.sounds == ["ˈlæntɚn", "ˈlæpˌtɑp"])
        #expect(lines.first?.expected == ["ˈlæntɚn"])
        #expect(lines.last?.expected == ["ˈiðɚ", "ˈaɪðɚ"])
    }

    @Test
    internal func `REQ-REV-11 an everyday word comes before a rare name, and only that is certain`()
        throws
    {
        let house = [
            try SpellingReviewFixture.entry("house", .word, [("haʊs", ["cmudict"])]),
            try SpellingReviewFixture.entry("House", .name, [("haʊs", ["cmudict"])]),
        ]
        // The surname Jordan is common.
        let jordan = [
            try SpellingReviewFixture.entry("jordan", .word, [("ˈdʒɔɹdən", ["cmudict"])]),
            try SpellingReviewFixture.entry("Jordan", .name, [("ˈdʒɔɹdən", ["cmudict"])]),
        ]
        let controls = try Self.controls([house, jordan])
        #expect(controls.orderLines.map(\.subject) == ["house"])
        let line = try #require(controls.orderLines.first)
        let word = try SpellingReviewFixture.number(of: .word, in: line.question)
        #expect(try Self.isRight(#""order": [\#(word)]"#, for: line))
        #expect(try !Self.isRight(#""order": [\#(3 - word)]"#, for: line))
    }

    @Test
    internal func `REQ-REV-11 a large city comes before its small namesakes`() throws {
        let lima = try ["Lima, Montana", "Lima, Ohio"].map { context in
            try SpellingReviewFixture.entry(
                "Lima",
                .place,
                [("ˈlaɪmə", ["wikipedia"])],
                context: context,
                detail: nil)
        }
        let line = try #require(try Self.controls([lima]).orderLines.first)
        let ohio = try #require(
            line.question.meanings.firstIndex { $0.context == "Lima, Ohio" })
        #expect(try Self.isRight(#""order": [\#(ohio + 1)]"#, for: line))
    }

    @Test
    internal func `REQ-REV-11 two uses with each other's sound must be given their own`() throws {
        let item = try #require(
            try EvaluationSet.read(root: EvaluationTests.repository).first { item in
                item.record.spelling == "conflict"
            })
        let uses = item.record.pronunciations.map { ($0.ipa, $0.tags.filter(\.isInSense)) }
        let entries = try uses.map { ipa, sense in
            try SpellingReviewFixture.use(
                "conflict",
                [(ipa, ["cmudict"])],
                detail: "x\(sense)",
                sense: sense)
        }
        let line = try #require(
            try Self.controls([entries]).orderLines.first { $0.hiddenGroup == "sound" })
        let first = line.question.meanings[0]
        let own = try #require(entries.first { $0.sense.map(\.code) == first.sense })
            .pronunciations[0].ipa
        let letter = try SpellingReviewFixture.letter(of: own, in: line.question)
        // The line gives the first use the other's sound.
        #expect(first.sounds.map(OrderQuestion.letter) != [letter])
        #expect(try Self.isRight(#""order": [1], "say": {"1": "\#(letter)"}"#, for: line))
        #expect(try !Self.isRight(#""order": [1]"#, for: line))
    }
}
