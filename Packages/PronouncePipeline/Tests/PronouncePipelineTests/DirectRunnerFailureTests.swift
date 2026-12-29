import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of what a run of direct calls does after a bad call, a bad chunk, or a signal
/// (REQ-GEN-12, P-GEN-13, D-519).
internal struct DirectRunnerFailureTests {
    /// Whether the log names the files 1 to their number, each once, as a commit needs.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: True when it does.
    /// - Throws: An error when the log cannot be read.
    private static func isWithoutGap(in root: URL) throws -> Bool {
        let answers = DirectAnswers(list: .missingNames, root: root)
        let names = (0..<answers.files().count).map { answers.name(of: $0 + 1) }
        let files = answers.files()
            .map { "missing-names/\($0.deletingPathExtension().lastPathComponent)" }
        return try answers.logLines().map(\.chunk) == names && files == names
    }

    /// The name that begins a chunk of a first run.
    ///
    /// - Parameter chunk: The chunk's place, from 0.
    /// - Returns: The name.
    private static func firstName(of chunk: Int) -> String {
        DirectStandIn.questions(chunk * 500 + 1)[chunk * 500].text
    }

    @Test
    internal func `REQ-GEN-12 a failed call leaves no gap in the numbers`() async throws {
        let root = try TemporaryRoot()
        let bad = Self.firstName(of: 1)
        let first = try await DirectStandIn(callsAtOnce: 4).run(3_000, in: root.url) { lines, _ in
            lines.contains(bad)
                ? DirectStandIn.failed() : DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(first.last == "done")
        #expect(
            first.reports.contains { $0.hasPrefix("put aside, to be asked in the next run: 1") })
        #expect(try DirectStandIn.saved(in: root.url).count == 2_500)
        #expect(try Self.isWithoutGap(in: root.url))
        _ = try await DirectStandIn().run(3_000, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(Set(try DirectStandIn.saved(in: root.url)).count == 3_000)
        #expect(try Self.isWithoutGap(in: root.url))
    }

    @Test
    internal func `REQ-GEN-12 chunks have other hidden names, counted on from the saved files`()
        async throws
    {
        let root = try TemporaryRoot()
        let hidden = DirectStandIn.hidden(30)
        var seen: [Set<String>] = []
        for chunks in [1, 2] {
            let log = try await DirectStandIn(chunks: chunks, callsAtOnce: 1, hidden: hidden).run(
                1_500, in: root.url
            ) { lines, _ in
                DirectStandIn.reply(lines.map(DirectStandIn.answer))
            }
            seen += log.calls.map { Set($0.filter { $0.hasPrefix("Peabod") }) }
        }
        #expect(seen.map(\.count) == [10, 10, 10])
        #expect(seen.reduce(into: Set()) { $0.formUnion($1) }.count == 30)
    }

    @Test
    internal func `REQ-GEN-12 a file without a line in the log is removed and asked again`()
        async throws
    {
        let root = try TemporaryRoot()
        let right = { @Sendable (lines: [String], _: Int) in
            DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        _ = try await DirectStandIn(chunks: 1).run(1_500, in: root.url, answer: right)
        try root.write(
            Data("Balatg|ˈbɑlɡən|||\n".utf8), to: "data/direct/missing-names/00002.txt")
        let log = try await DirectStandIn().run(1_500, in: root.url, answer: right)
        #expect(log.reports.first?.hasPrefix("missing-names/00002 had no line in the log") == true)
        #expect(try DirectStandIn.saved(in: root.url).count == 1_500)
        #expect(try Self.isWithoutGap(in: root.url))
    }

    @Test
    internal func `REQ-GEN-12 a log that lost lines stops the run, and no file is removed`()
        async throws
    {
        let root = try TemporaryRoot()
        for name in ["00001", "00002"] {
            try root.write(
                Data("Bal\(name)|ˈbɑlɡən|||\n".utf8), to: "data/direct/missing-names/\(name).txt")
        }
        await #expect(throws: PipelineError.self) {
            try await DirectStandIn().run(20, in: root.url) { _, _ in DirectStandIn.failed() }
        }
        #expect(try DirectStandIn.saved(in: root.url).count == 2)
    }

    @Test(arguments: [(1, 1), (2, 1), (3, 0)])
    internal func `P-GEN-13 a failed call is made again, three times in all`(
        failures: Int, kept: Int
    ) async throws {
        let root = try TemporaryRoot()
        let log = try await DirectStandIn().run(20, in: root.url) { lines, call in
            call <= failures
                ? DirectStandIn.failed(#"exit status 3, "overloaded""#)
                : DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(log.calls.count == min(failures + 1, 3))
        #expect(log.pauses == Array([30, 120].prefix(failures)))
        #expect(try DirectStandIn.saved(in: root.url).count == kept * 20)
        #expect(log.last == "done")
        #expect(
            log.reports.contains { $0.contains(#"exit status 3, "overloaded""#) } == (kept == 0))
    }

    @Test
    internal func `REQ-GEN-12 a reached limit stops the run and is not tried again`() async throws {
        let root = try TemporaryRoot()
        let log = try await DirectStandIn().run(1_500, in: root.url) { _, _ in
            var reply = DirectStandIn.failed()
            reply.isAtLimit = true
            return reply
        }
        #expect(log.calls.count == 1)
        #expect(log.pauses.isEmpty)
        #expect(try DirectStandIn.saved(in: root.url).isEmpty)
        #expect(log.last == "stopped: the limit is reached")
    }

    @Test
    internal func `P-GEN-13 a chunk with too few close hidden names is put aside with its answers`()
        async throws
    {
        for (close, isKept) in [(6, false), (7, true), (8, true)] {
            let root = try TemporaryRoot()
            let good = Set(DirectStandIn.hidden.prefix(close).map(\.question.name))
            let log = try await DirectStandIn().run(520, in: root.url) { lines, _ in
                DirectStandIn.reply(
                    lines.map { line in
                        !lines.contains(Self.firstName(of: 0)) || good.contains(line)
                            ? DirectStandIn.answer(line) : DirectStandIn.wrong(line)
                    })
            }
            // The chunk after it is asked and kept in any case.
            #expect(try DirectStandIn.saved(in: root.url).count == (isKept ? 520 : 20))
            #expect(log.last == "done")
            let shown = log.reports.filter { $0.contains("accepted: ˈpibədi") }
            #expect(shown.count == (isKept ? 0 : 10))
            #expect(isKept || shown.contains("  Peabodaaj|ˈtoʊtəl|||; accepted: ˈpibədi"))
            #expect(isKept || log.reports.contains { $0.contains("only 6 of 10 hidden names") })
        }
    }

    @Test(arguments: [(4, "done", 9), (5, "stopped: 5 chunks in a row were put aside", 5)])
    internal func `P-GEN-13 five chunks put aside in a row stop the run, and a kept one resets`(
        bad: Int, end: String, chunks: Int
    ) async throws {
        let root = try TemporaryRoot()
        // Bad ones, a good one, and as many bad ones again.
        let count = (2 * bad + 1) * 500
        let standIn = DirectStandIn(callsAtOnce: 1)
        let log = try await standIn.run(count, in: root.url) { lines, _ in
            let isGood = lines.contains(Self.firstName(of: bad))
            return DirectStandIn.reply(
                lines.map(isGood ? DirectStandIn.answer : DirectStandIn.wrong))
        }
        #expect(log.last == end)
        #expect(log.calls.count == chunks)
        #expect(try DirectStandIn.saved(in: root.url).count == (bad == 4 ? 500 : 0))
    }

    @Test
    internal func `REQ-GEN-12 the first signal keeps the calls under way and starts no other`()
        async throws
    {
        let root = try TemporaryRoot()
        let stop = DirectStop()
        let log = try await DirectStandIn(stop: stop).run(1_500, in: root.url) { lines, call in
            // The signal comes during the first call, whose answer lacks a line.
            if call == 1 {
                _ = stop.interrupt()
                return DirectStandIn.reply(lines.dropLast().map(DirectStandIn.answer))
            }
            return DirectStandIn.reply(lines.map(DirectStandIn.answer))
        }
        #expect(log.calls.map(\.count) == [510, 1])
        #expect(try DirectStandIn.saved(in: root.url).count == 500)
        #expect(log.last == "stopped: a signal asked for it")
    }

    @Test
    internal func `REQ-GEN-12 a call that fails once the run stops is not made again`() async throws
    {
        let root = try TemporaryRoot()
        let stop = DirectStop()
        let log = try await DirectStandIn(stop: stop).run(1_500, in: root.url) { _, _ in
            _ = stop.interrupt()
            return DirectStandIn.failed()
        }
        #expect(log.calls.count == 1)
        #expect(log.pauses.isEmpty)
        #expect(log.last == "stopped: a signal asked for it")
    }

    @Test
    internal func `REQ-GEN-12 a stop cuts a pause short`() async {
        let stop = DirectStop()
        let slept = DirectRunLog()
        await stop.pause(5) { _ in
            slept.add(pause: 1)
            if slept.pauses.count == 2 {
                stop.stop()
            }
        }
        #expect(slept.pauses.count == 2)
        let whole = DirectRunLog()
        await DirectStop().pause(5) { _ in whole.add(pause: 1) }
        #expect(whole.pauses.count == 5)
    }

    @Test(arguments: [(2, "done"), (3, "stopped: 3 chunks in a row told no used share")])
    internal func `P-GEN-13 three chunks in a row without a used share stop the run`(
        silent: Int, end: String
    ) async throws {
        let root = try TemporaryRoot()
        // Silent ones, one that tells its share, and as many silent ones again.
        let log = try await DirectStandIn(callsAtOnce: 1).run((2 * silent + 1) * 500, in: root.url)
        { lines, call in
            DirectStandIn.reply(
                lines.map(DirectStandIn.answer), used: call == silent + 1 ? 0.25 : nil)
        }
        #expect(log.last.hasPrefix(end))
        #expect(log.calls.count == (silent == 2 ? 5 : 3))
        let shares = try DirectAnswers(list: .missingNames, root: root.url).logLines()
            .map(\.usedShare)
        #expect(shares == (silent == 2 ? [nil, nil, 0.25, nil, nil] : [nil, nil, nil]))
    }

    @Test
    internal func `REQ-GEN-12 the share stops the run after a chunk put aside too`() async throws {
        let root = try TemporaryRoot()
        let log = try await DirectStandIn().run(1_500, in: root.url) { lines, _ in
            DirectStandIn.reply(lines.map(DirectStandIn.wrong), used: 0.80)
        }
        #expect(log.calls.count == 1)
        #expect(log.last.contains("80% of the week used"))
    }
}
