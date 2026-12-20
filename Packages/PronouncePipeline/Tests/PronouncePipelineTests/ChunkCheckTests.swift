import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the judgment of a chunk (REQ-GEN-4, P-GEN-4, D-318, D-319).
internal struct ChunkCheckTests {
    /// The letters a made-up place's name is spelled with.
    private static let letters = Array("bcdfghklmnprstvz")

    /// The canaries' pronunciation as the dictionary has it.
    private static let canaryIPA = "ˈpibədi"

    /// A pronunciation far from the canaries'.
    private static let farIPA = "ˈbænənə"

    /// The made-up places' pronunciation.
    private static let townIPA = "ˈtaʊn"

    /// The canaries' names.
    private static let canaryNames = ["Peabody", "Peabodia", "Peabodo", "Peabodu", "Peabode"]

    /// The five canaries of a place chunk.
    internal static let canaries = canaryNames.map { name in
        Canary(
            line: GapLine(spelling: name, context: name + ", Massachusetts"),
            accepted: [canaryIPA])
    }

    /// A made-up place line, its name spelled from its number.
    ///
    /// - Parameter number: The line's number.
    /// - Returns: The line.
    internal static func place(_ number: Int) -> GapLine {
        var name = "Ta"
        var rest = number
        repeat {
            name.append(letters[rest % letters.count])
            rest /= letters.count
        } while rest > 0
        return GapLine(spelling: name, context: name + ", Ohio")
    }

    /// A record line answering a line.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - kind: The kind answered.
    ///   - ipa: The pronunciation.
    /// - Returns: The answer line.
    internal static func answer(_ line: GapLine, kind: String, ipa: String) -> String {
        let context = line.context.isEmpty ? "" : #", "context": "\#(line.context)""#
        return #"{"spelling": "\#(line.spelling)", "kind": "\#(kind)"\#(context), "#
            + #""prons": [{"ipa": "\#(ipa)", "label": "local"}]}"#
    }

    /// A place's answer with the town's pronunciation.
    ///
    /// - Parameter line: The line.
    /// - Returns: The answer line.
    internal static func answer(_ line: GapLine) -> String {
        answer(line, kind: "place", ipa: townIPA)
    }

    /// A place's answer.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - ipa: The pronunciation.
    /// - Returns: The answer line.
    internal static func answer(_ line: GapLine, ipa: String) -> String {
        answer(line, kind: "place", ipa: ipa)
    }

    /// A chunk of 200 lines and five canaries, answered well, with `close` canaries close.
    ///
    /// - Parameter close: How many canaries are answered close.
    /// - Returns: The lines and the answers.
    private static func chunk(close: Int = 5) -> (lines: [GapLine], answers: [String]) {
        let lines = (0..<PipelineConstants.chunkLines).map(place)
        let canaryAnswers = canaries.enumerated().map { index, canary in
            answer(canary.line, ipa: index < close ? canaryIPA : farIPA)
        }
        return (lines + canaries.map(\.line), lines.map { answer($0) } + canaryAnswers)
    }

    @Test
    internal func `REQ-GEN-4 a chunk answered well is accepted without its canaries`() {
        let (lines, answers) = Self.chunk()
        let check = ChunkCheck(lines: lines, canaries: Self.canaries, answers: answers)
        #expect(check.isAccepted)
        #expect(check.asked == 205)
        #expect(check.failures == 0)
        #expect(check.closeCanaries == 5)
        #expect(check.kept.count == 200)
        #expect(check.failed.isEmpty)
        // D-323: kept answers are not reviewed.
        #expect(check.kept.allSatisfy { $0.pronunciations.allSatisfy { !$0.reviewed } })
        #expect(!check.kept.contains { $0.spelling.hasPrefix("Peabod") })
    }

    @Test
    internal func `P-GEN-4 three close canaries reject, four accept`() {
        let three = Self.chunk(close: 3)
        #expect(
            !ChunkCheck(lines: three.lines, canaries: Self.canaries, answers: three.answers)
                .isAccepted)
        let four = Self.chunk(close: 4)
        let check = ChunkCheck(lines: four.lines, canaries: Self.canaries, answers: four.answers)
        #expect(check.isAccepted)
        #expect(check.closeCanaries == 4)
    }

    @Test
    internal func `P-GEN-4 fewer than four close canaries reject, however few canaries there are`()
    {
        let (lines, answers) = Self.chunk()
        let plain = Array(lines.prefix(PipelineConstants.chunkLines))
        let plainAnswers = Array(answers.prefix(PipelineConstants.chunkLines))
        // R4-41: no canaries, or three all close, once lowered the floor to their number.
        #expect(!ChunkCheck(lines: plain, canaries: [], answers: plainAnswers).isAccepted)
        let three = Array(Self.canaries.prefix(3))
        let check = ChunkCheck(
            lines: plain + three.map(\.line),
            canaries: three,
            answers: plainAnswers + three.map { Self.answer($0.line, ipa: Self.canaryIPA) })
        #expect(check.closeCanaries == 3)
        #expect(!check.isAccepted)
    }

    @Test
    internal func `D-318 twenty failures of 205 lines pass, twenty-one reject`() {
        let (lines, answers) = Self.chunk()
        let twenty = ChunkCheck(
            lines: lines, canaries: Self.canaries, answers: Array(answers.dropFirst(20)))
        #expect(twenty.failures == 20)
        #expect(twenty.isAccepted)
        #expect(twenty.failed == Array(lines.prefix(20)))
        #expect(twenty.kept.count == 180)
        let twentyOne = ChunkCheck(
            lines: lines, canaries: Self.canaries, answers: Array(answers.dropFirst(21)))
        #expect(twentyOne.failures == 21)
        #expect(!twentyOne.isAccepted)
    }

    @Test
    internal func `D-318 a missing line, an extra answer, and a line answered twice`() {
        let (lines, answers) = Self.chunk()
        var changed = answers
        changed.remove(at: 0)  // Line 0 is missing.
        changed.append(answers[2])  // Line 2 is answered twice.
        changed.append(Self.answer(GapLine(spelling: "Nowhere", context: "Nowhere, Ohio")))
        let check = ChunkCheck(lines: lines, canaries: Self.canaries, answers: changed)
        #expect(check.failures == 3)
        #expect(check.failed == [lines[0], lines[2]])
        #expect(check.kept.count == 198)
        #expect(check.isAccepted)
    }

    @Test
    internal func `D-318 a place line answered as a name, or with invalid IPA, fails`() {
        let (lines, answers) = Self.chunk()
        var changed = answers
        changed[0] = Self.answer(
            GapLine(spelling: lines[0].spelling), kind: "name", ipa: Self.townIPA)
        changed[1] = Self.answer(lines[1], kind: "name", ipa: Self.townIPA)
        changed[3] = Self.answer(lines[3], ipa: "tawn")
        let check = ChunkCheck(lines: lines, canaries: Self.canaries, answers: changed)
        // The name without a context answers no line asked; the name with one is invalid.
        #expect(check.failures == 4)
        #expect(check.failed == [lines[0], lines[1], lines[3]])
    }

    @Test
    internal func `D-318 two place lines with one spelling are told apart by context`() {
        let illinois = GapLine(spelling: "Springfield", context: "Springfield, Illinois")
        let ohio = GapLine(spelling: "Springfield", context: "Springfield, Ohio")
        let lines = [illinois, ohio] + Self.canaries.map(\.line)
        let canaryAnswers = Self.canaries.map { Self.answer($0.line, ipa: Self.canaryIPA) }
        let both = ChunkCheck(
            lines: lines,
            canaries: Self.canaries,
            answers: [Self.answer(illinois), Self.answer(ohio)] + canaryAnswers
        )
        #expect(both.kept.map(\.context) == ["Springfield, Illinois", "Springfield, Ohio"])
        let one = ChunkCheck(
            lines: lines,
            canaries: Self.canaries,
            answers: [Self.answer(illinois), Self.answer(illinois)] + canaryAnswers
        )
        // Illinois answered twice, Ohio missing.
        #expect(one.failures == 2)
        #expect(one.kept.isEmpty)
    }

    @Test
    internal func `D-319 a canary is close to a pronunciation of the entry in General American`() {
        let canary = Canary(
            line: GapLine(spelling: "Worcester", context: "Worcester, Massachusetts"),
            accepted: ["ˈwʊstɚ", "ˈwʊstə"])
        // One edit with the stress right is close (P-EVAL-3); far is not.
        for (ipa, close) in [("ˈwʊstɚ", true), ("ˈwʊsɚ", true), ("ˈwɔɹˌtʃɛstɚ", false)] {
            let check = ChunkCheck(
                lines: [canary.line],
                canaries: [canary],
                answers: [Self.answer(canary.line, ipa: ipa)]
            )
            #expect(check.closeCanaries == (close ? 1 : 0), "\(ipa)")
        }
    }
}
