import Testing

@testable import PronouncePipeline

/// Tests of the review's list `sounds`, the second look at a doubtful pronunciation (REQ-REV-15).
internal struct SoundLineTests {
    /// A question about *lantern*.
    ///
    /// - Parameters:
    ///   - sounds: The pronunciations.
    ///   - guided: Those that only the guides give.
    ///   - basis: What it depends on.
    /// - Returns: The question.
    private static func question(
        _ sounds: [String] = ["ˈlændɪŋ", "ˈlæntɚn"], guided: [String] = [], basis: String = "a 1"
    ) -> SoundQuestion {
        SoundQuestion(
            spelling: "lantern",
            about: "Word",
            sounds: sounds,
            guided: guided,
            doubted: sounds[0],
            proposed: nil,
            popularity: 80,
            basis: basis
        )
    }

    /// The answer that names pronunciations by their letters in the line.
    ///
    /// - Parameters:
    ///   - sounds: The pronunciations.
    ///   - question: The line.
    /// - Returns: The answer.
    /// - Throws: An error when the line lacks one.
    private static func answer(naming sounds: [String], in question: SoundQuestion) throws
        -> SoundAnswerLine
    {
        let letters = try sounds.map { sound in
            OrderQuestion.letter(try #require(question.shown.firstIndex(of: sound)))
        }
        return try #require(SoundAnswerLine.read("1|" + (letters.isEmpty ? "0" : letters.joined())))
    }

    @Test
    internal func `REQ-REV-15 a line shuffles the sounds, and marks only what a guide gives`() {
        var firsts: Set<String> = []
        for number in 1...20 {
            let question = Self.question(guided: ["ˈlæntɚn"], basis: "a \(number)")
            let line = question.line(number: 4)
            let ways = [
                "4 | lantern | Word | a /ˈlændɪŋ/ | b /ˈlæntɚn/ (guide)",
                "4 | lantern | Word | a /ˈlæntɚn/ (guide) | b /ˈlændɪŋ/",
            ]
            #expect(ways.contains(line))
            #expect(line == question.line(number: 4))
            firsts.insert(line)
        }
        #expect(firsts.count == 2)
    }

    @Test
    internal func `REQ-REV-15 an answer is letters, or 0 and the right sound`() {
        #expect(SoundAnswerLine.read("7|ab")?.letters == ["a", "b"])
        #expect(SoundAnswerLine.read("7 | b, a")?.letters == ["b", "a"])
        #expect(SoundAnswerLine.read("7|0")?.letters.isEmpty == true)
        #expect(SoundAnswerLine.read("7|0")?.ipa == nil)
        #expect(SoundAnswerLine.read("7|0|/ˈtʃʌmli/")?.ipa == "ˈtʃʌmli")
        #expect(SoundAnswerLine.read(#"{"n": 7, "right": "ab"}"#) == SoundAnswerLine.read("7|ab"))
        #expect(SoundAnswerLine.read("7") == nil)
        #expect(SoundAnswerLine.read("7|") == nil)
        #expect(SoundAnswerLine.read("7|a|b|c") == nil)
        #expect(SoundAnswerLine.read("lantern") == nil)
    }

    @Test
    internal func `REQ-REV-15 what is kept names the sounds, not the letters`() throws {
        let line = SoundLine(question: Self.question())
        let named = try Self.answer(naming: ["ˈlæntɚn"], in: line.question)
        guard case .kept(let kept) = line.verdict(on: named) else {
            Issue.record("a letter of the line is an answer")
            return
        }
        #expect(kept?.right == ["ˈlæntɚn"] && kept?.own == nil)
        #expect(kept?.identity == line.fingerprint && kept?.spelling == "lantern")
        // Of a sound the reviewer writes, only one beside no right letter counts, and it is valid.
        guard case .kept(let own) = line.verdict(on: try #require(.read("1|0|ˈtʃʌmli"))),
            case .kept(let beside) = line.verdict(on: try #require(.read("1|ab|ˈtʃʌmli"))),
            case .failed = line.verdict(on: try #require(.read("1|0|chumley"))),
            case .failed = line.verdict(on: try #require(.read("1|c"))),
            case .failed = line.verdict(on: try #require(.read("1|aa")))
        else {
            Issue.record("a letter the line lacks, one given twice, and bad IPA are no answers")
            return
        }
        #expect(own?.right.isEmpty == true && own?.own == "ˈtʃʌmli" && beside?.own == nil)
    }

    @Test
    internal func `REQ-REV-11 a hidden line wants every right sound and no other`() throws {
        let sounds = ["ˈlændɪŋ", "ˈlæntɚn"]
        let planted = SoundLine(question: Self.question(), expected: [sounds[1]])
        let variants = SoundLine(question: Self.question(), expected: sounds)
        #expect(planted.isHidden && planted.hiddenGroup == HiddenSort.planted.rawValue)
        #expect(variants.hiddenGroup == HiddenSort.variants.rawValue)
        #expect(SoundLine(question: Self.question()).hiddenGroup.isEmpty)
        let isRight = { (line: SoundLine, named: [String]) in
            if case .right = line.verdict(on: try Self.answer(naming: named, in: line.question)) {
                return true
            }
            return false
        }
        #expect(try isRight(planted, [sounds[1]]))
        #expect(try !isRight(planted, [sounds[0]]))
        #expect(try !isRight(planted, sounds))
        #expect(try isRight(variants, sounds.reversed()))
        #expect(try !isRight(variants, [sounds[0]]))
        #expect(try !isRight(variants, []))
    }

    @Test
    internal func `REQ-REV-15 an answer holds for the same sounds of the same entries`() {
        let first = Self.question()
        #expect(first.identity.count == PipelineConstants.lookDigits)
        #expect(Self.question(guided: ["ˈlæntɚn"]).identity == first.identity)
        #expect(Self.question(basis: "b 1").identity != first.identity)
        #expect(Self.question(["ˈlændɪŋ", "ˈlæntən"]).identity != first.identity)
        let answers = SoundAnswers([
            SoundAnswer(identity: first.identity, spelling: "lantern", right: [], own: nil)
        ])
        #expect(answers.answer(to: first) != nil)
        #expect(answers.answer(to: Self.question(basis: "b 1")) == nil)
    }
}
