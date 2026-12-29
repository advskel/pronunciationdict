import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the run of direct calls (REQ-GEN-12, P-GEN-13, D-502).
internal struct DirectRunnerTests {
    @Test
    internal func `REQ-GEN-12 a run asks every name with ten hidden ones and saves the answers`()
        async throws
    {
        let root = try TemporaryRoot()
        let log = try await DirectStandIn().run(1_100, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(log.calls.map(\.count).sorted() == [110, 510, 510])
        #expect(log.calls[0].contains("Balaaa | Kazakhstan"))
        let saved = try DirectStandIn.saved(in: root.url)
        #expect(saved.count == 1_100)
        #expect(!saved.contains { $0.hasPrefix("Peabod") })
        #expect(log.last == "done")
        let answers = DirectAnswers(list: .missingNames, root: root.url)
        #expect(try answers.records().count == 1_100)
        #expect(try answers.records().allSatisfy { $0.pronunciations.allSatisfy { !$0.reviewed } })
        #expect(try answers.logLines().map(\.kept).sorted() == [100, 500, 500])
    }

    @Test
    internal func `REQ-GEN-12 what is missing, refused, or answered twice is asked again`()
        async throws
    {
        let root = try TemporaryRoot()
        let log = try await DirectStandIn().run(20, in: root.url) { lines, call in
            var answers = lines.map(DirectStandIn.answer)
            if call == 1 {
                answers.removeAll { $0.hasPrefix("Balaaa") }
                answers.append(DirectStandIn.answer("Balaab"))
                answers = answers.map { $0.hasPrefix("Balaac") ? "Balaac|ʁa|||" : $0 }
            }
            return DirectStandIn.reply(answers)
        }
        let again = try #require(log.calls.dropFirst().first)
        #expect(again.map { String($0.prefix(6)) } == ["Balaaa", "Balaab", "Balaac"])
        #expect(try DirectStandIn.saved(in: root.url).count == 20)
    }

    @Test
    internal func `P-GEN-13 a name without an answer after three tries is listed and not asked`()
        async throws
    {
        let root = try TemporaryRoot()
        let without = { @Sendable (lines: [String], _: Int) in
            DirectStandIn.reply(lines.filter { !$0.hasPrefix("Balaaa") }.map(DirectStandIn.answer))
        }
        let log = try await DirectStandIn().run(20, in: root.url, answer: without)
        #expect(log.calls.count == PipelineConstants.directTries)
        #expect(try DirectStandIn.saved(in: root.url).last == "Balaaa|?|||")
        let second = try await DirectStandIn().run(20, in: root.url, answer: without)
        #expect(second.calls.isEmpty)
        // Only a run for them asks it once more, and an answer ends that.
        let last = try await DirectStandIn(isLastAsking: true).run(20, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(last.calls.map(\.count) == [11])
        let answers = DirectAnswers(list: .missingNames, root: root.url)
        #expect(try answers.unansweredNames().isEmpty)
        #expect(try answers.records().count == 20)
        let none = try await DirectStandIn(isLastAsking: true).run(20, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(none.calls.isEmpty)
    }

    @Test
    internal func `REQ-GEN-12 a run stops at the share and goes on from there`() async throws {
        let root = try TemporaryRoot()
        let first = try await DirectStandIn().run(1_500, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer), used: 0.80)
        }
        #expect(first.calls.count == 1)
        #expect(first.last.contains("80% of the week used"))
        #expect(try DirectStandIn.saved(in: root.url).count == 500)
        _ = try await DirectStandIn().run(1_500, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(try DirectStandIn.saved(in: root.url).count == 1_500)
        #expect(Set(try DirectStandIn.saved(in: root.url)).count == 1_500)
    }

    @Test
    internal func `REQ-GEN-12 --chunks ends a run early`() async throws {
        let root = try TemporaryRoot()
        _ = try await DirectStandIn(chunks: 2).run(1_500, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(try DirectStandIn.saved(in: root.url).count == 1_000)
    }
}
