import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the review's list `looks`, the second look at a proposed change (REQ-REV-10).
internal struct LookLineTests {
    /// A change of *koch*.
    ///
    /// - Parameters:
    ///   - about: What it is about.
    ///   - proposed: The version proposed.
    /// - Returns: The change.
    private static func proposal(about: String = "which order?", proposed: String = "1, then 2")
        -> ReviewProposal
    {
        ReviewProposal(
            list: "order",
            subject: "koch",
            about: about,
            today: "2, then 1",
            proposed: proposed,
            popularity: 9,
            basis: "abc"
        )
    }

    /// The answer that picks a version.
    ///
    /// - Parameter pick: The version.
    /// - Returns: The answer.
    /// - Throws: An error of the decoder.
    private static func answer(_ pick: Int) throws -> LookAnswerLine {
        try JSONDecoder().decode(
            LookAnswerLine.self, from: Data(#"{"n": 1, "pick": \#(pick)}"#.utf8))
    }

    @Test
    internal func `REQ-REV-10 a line gives both versions and not which is today's`() throws {
        var firsts: Set<Bool> = []
        for number in 1...20 {
            let look = LookLine(proposal: Self.proposal(proposed: "\(number), then 0"))
            let line = look.line(number: 4)
            let isFirst = line == "4 | koch | which order? | 1 \(number), then 0 | 2 2, then 1"
            #expect(
                isFirst || line == "4 | koch | which order? | 1 2, then 1 | 2 \(number), then 0")
            firsts.insert(isFirst)
            // Picking the proposed one agrees; the other, or neither, does not.
            let agreed = try [0, 1, 2].filter { pick in
                guard case .kept(let kept) = look.verdict(on: try Self.answer(pick)) else {
                    return false
                }
                return kept?.isAgreed == true
            }
            #expect(agreed == [isFirst ? 1 : 2])
        }
        #expect(firsts.count == 2)
        guard case .failed = LookLine(proposal: Self.proposal()).verdict(on: try Self.answer(3))
        else {
            Issue.record("a pick of 3 is no answer")
            return
        }
    }

    @Test
    internal func `REQ-REV-10 a pick is written in short, or as an object`() {
        #expect(LookAnswerLine.read("7|2") == LookAnswerLine.read(#"{"n": 7, "pick": 2}"#))
        #expect(LookAnswerLine.read("7|2")?.pick == 2)
        #expect(LookAnswerLine.read("7|two") == nil)
        #expect(LookAnswerLine.read("7") == nil)
    }

    @Test
    internal func `REQ-REV-10 a look holds for a change, whatever else is said about it`() {
        let first = Self.proposal()
        #expect(first.identity.count == PipelineConstants.lookDigits)
        #expect(Self.proposal(about: "which order? now described").identity == first.identity)
        #expect(Self.proposal(proposed: "1").identity != first.identity)
        let looks = LookAnswers(agreed: [first.identity: false])
        #expect(looks.verdict(on: first) == .refused)
        #expect(looks.verdict(on: Self.proposal(proposed: "1")) == .notAsked)
    }

    @Test
    internal func `REQ-REV-11 a hidden look is right when the true version is picked`() throws {
        let look = LookLine(proposal: Self.proposal(), sort: .order)
        let isFirst = look.line(number: 1).contains("| 1 1, then 2")
        guard case .right = look.verdict(on: try Self.answer(isFirst ? 1 : 2)),
            case .wrong = look.verdict(on: try Self.answer(isFirst ? 2 : 1)),
            case .wrong = look.verdict(on: try Self.answer(0))
        else {
            Issue.record("the true version is the proposed one")
            return
        }
    }
}
