import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the judgment of a review chunk's answers (REQ-REV-3, P-REV-4).
internal struct SenseCheckTests {
    /// The question about *lead*.
    private static let lead = SenseQuestion(
        spelling: "lead",
        sounds: [
            SenseQuestionSound(ipa: "lid", lang: nil, tags: ["verb"], usages: []),
            SenseQuestionSound(ipa: "lɛd", lang: nil, tags: ["noun"], usages: ["metal", "pencil"]),
        ],
        popularity: 1
    )

    /// An answer's group.
    ///
    /// - Parameters:
    ///   - sounds: The sounds' numbers.
    ///   - parts: The parts of speech's codes.
    ///   - hint: The hint, if any.
    /// - Returns: The group.
    private static func group(_ sounds: [Int], _ parts: [String], _ hint: String? = nil)
        -> SenseGroupLine
    {
        SenseGroupLine(sounds: sounds, parts: parts, hint: hint)
    }

    /// The check of one asked line.
    ///
    /// - Parameter groups: The answer's groups.
    /// - Returns: The check.
    private static func check(_ groups: [SenseGroupLine]) -> SenseCheck {
        SenseCheck(
            lines: [SenseControl(question: lead, isHidden: false, expected: [])],
            answers: [SenseAnswerLine(number: 1, groups: groups)])
    }

    /// A chunk of hidden lines of *lead* and one asked line, answered.
    ///
    /// - Parameters:
    ///   - right: How many of ten hidden lines are answered rightly.
    ///   - missing: How many of the asked lines have no answer.
    /// - Returns: The check.
    private static func chunk(right: Int, missing: Int) -> SenseCheck {
        let expected = [
            SenseControl.Meaning(sounds: [1], parts: ["verb"]),
            SenseControl.Meaning(sounds: [2], parts: []),
        ]
        let split = [group([1], ["verb"]), group([2], ["noun"], "metal")]
        let hidden = Array(
            repeating: SenseControl(question: lead, isHidden: true, expected: expected), count: 10)
        let asked = Array(
            repeating: SenseControl(question: lead, isHidden: false, expected: []), count: 20)
        let answers = (1...30).compactMap { number -> SenseAnswerLine? in
            guard number <= 30 - missing else {
                return nil
            }
            return SenseAnswerLine(
                number: number, groups: number > right && number <= 10 ? [] : split)
        }
        return SenseCheck(lines: hidden + asked, answers: answers)
    }

    @Test
    internal func `REQ-REV-3 an answer keeps the sounds by their IPA`() {
        let kept = Self.check([Self.group([2], ["noun"], "metal"), Self.group([1], ["verb"])]).kept
        #expect(kept.first?.groups.map { $0.sounds.map(\.ipa) } == [["lɛd"], ["lid"]])
        #expect(kept.first?.groups.map(\.hint) == ["metal", nil])
        #expect(Self.check([]).kept.first?.groups.isEmpty == true)
    }

    @Test
    internal func `REQ-REV-3 an answer that breaks a rule fails its line`() {
        let verb = Self.group([1], ["verb"])
        let refused = [
            // One group, a sound left out, one that is not there, the same sounds twice.
            [Self.group([1, 2], ["noun"])], [verb, Self.group([1], ["noun"])],
            [verb, Self.group([2, 3], ["noun"])],
            [Self.group([1, 2], ["noun"]), Self.group([2, 1], ["verb"])],
            // No part of speech, an unknown one, too many, a usage.
            [verb, Self.group([2], [])], [verb, Self.group([2], ["substantive"])],
            [verb, Self.group([2], ["noun", "verb", "adverb", "adjective"])],
            [verb, Self.group([2], ["usage:metal"])],
            // A hint of the reviewer's own, or of another group's sound.
            [verb, Self.group([2], ["noun"], "heavy")], [Self.group([1], ["verb"], "metal"), verb],
        ]
        for groups in refused {
            #expect(Self.check(groups).failures == 1, "\(groups)")
            #expect(Self.check(groups).kept.isEmpty)
        }
        // No answer, two, and one for no line.
        let line = [SenseControl(question: Self.lead, isHidden: false, expected: [])]
        let empty = SenseAnswerLine(number: 1, groups: [])
        #expect(SenseCheck(lines: line, answers: []).failures == 1)
        #expect(SenseCheck(lines: line, answers: [empty, empty]).failures == 1)
        #expect(
            SenseCheck(lines: line, answers: [empty, nil, SenseAnswerLine(number: 9, groups: [])])
                .failures == 2)
    }

    @Test
    internal func `P-REV-4 eight hidden lines right and a tenth failed is the least`() {
        #expect(Self.chunk(right: 8, missing: 3).isAccepted)
        #expect(!Self.chunk(right: 7, missing: 0).isAccepted)
        #expect(!Self.chunk(right: 10, missing: 4).isAccepted)
        #expect(Self.chunk(right: 9, missing: 0).wrong.count == 1)
        #expect(Self.chunk(right: 10, missing: 0).kept.count == 20)
    }

    @Test
    internal func `REQ-REV-3 a hidden word is right when its meanings are apart`() {
        let expected = [
            SenseControl.Meaning(sounds: [1], parts: ["verb"]),
            SenseControl.Meaning(sounds: [2], parts: ["noun"]),
        ]
        let split = SenseControl(question: Self.lead, isHidden: true, expected: expected)
        #expect(split.isRight([Self.group([1], ["verb"]), Self.group([2], ["noun", "verb"])]))
        #expect(!split.isRight([]))
        #expect(!split.isRight([Self.group([1], ["noun"]), Self.group([2], ["verb"])]))
        #expect(!split.isRight([Self.group([1, 2], ["verb"]), Self.group([2], ["noun"])]))
        let whole = SenseControl(question: Self.lead, isHidden: true, expected: [])
        #expect(whole.isRight([]))
        #expect(!whole.isRight([Self.group([1], ["verb"]), Self.group([2], ["noun"])]))
    }

    @Test
    internal func `REQ-REV-2 the evaluation set's words tell their meanings apart`() throws {
        let items = try EvaluationSet.read(root: EvaluationTests.repository)
        let item = try #require(items.first { $0.record.spelling == "lead" })
        let control = try #require(SenseControl.split(Self.lead, by: item))
        #expect(control.expected.map(\.sounds) == [[1], [2]])
        // With one of the sounds missing, nothing tells them apart.
        let half = SenseQuestion(
            spelling: "lead", sounds: Array(Self.lead.sounds.prefix(1)), popularity: 1)
        #expect(SenseControl.split(half, by: item) == nil)
    }
}
