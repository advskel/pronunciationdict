import Foundation
import PronounceKit
import Synchronization
import Testing

@testable import PronouncePipeline

/// Tests of the run of direct calls (REQ-GEN-12, P-GEN-13, D-502).
internal struct DirectRunnerTests {
    /// What the stand-in for the model was asked, and what the run said.
    private final class Log: Sendable {
        /// The lines of each call.
        private let asked = Mutex<[[String]]>([])

        /// The run's reports.
        private let said = Mutex<[String]>([])

        /// The lines of each call.
        var calls: [[String]] { asked.withLock { $0 } }

        /// The run's last report.
        var last: String { said.withLock { $0.last ?? "" } }

        /// Keeps a call.
        ///
        /// - Parameter lines: Its lines.
        /// - Returns: The number of calls so far.
        func add(call lines: [String]) -> Int {
            asked.withLock { calls in
                calls.append(lines)
                return calls.count
            }
        }

        /// Keeps a report.
        ///
        /// - Parameter line: The report.
        func add(report line: String) {
            said.withLock { $0.append(line) }
        }

        /// Has nothing to clean up.
        deinit {
            // Nothing.
        }
    }

    /// Ten names whose sound is known, all said alike.
    private static let hidden = (0..<10).map { place in
        HiddenName(
            question: DirectQuestion(name: "Peabod\(letters(place))", hint: ""),
            accepted: ["ˈpibədi"])
    }

    /// A name's ending, made of letters so that each name has its own search key.
    ///
    /// - Parameter number: A number.
    /// - Returns: Three letters.
    private static func letters(_ number: Int) -> String {
        [number / 676, number / 26 % 26, number % 26]
            .compactMap { UnicodeScalar(UInt8(97 + $0)) }.map(String.init).joined()
    }

    /// Some names to ask.
    ///
    /// - Parameter count: How many.
    /// - Returns: The names, each with a country.
    private static func questions(_ count: Int) -> [DirectQuestion] {
        (0..<count).map { DirectQuestion(name: "Bal\(letters($0))", hint: "Kazakhstan") }
    }

    /// A right answer to a line.
    ///
    /// - Parameter line: The line asked.
    /// - Returns: The answer.
    private static func answer(_ line: String) -> String {
        let name = line.components(separatedBy: " | ")[0]
        return "\(name)|\(name.hasPrefix("Peabod") ? "ˈpibədi" : "ˈbɑlɡən")|||"
    }

    /// A complete reply.
    ///
    /// - Parameters:
    ///   - lines: Its lines.
    ///   - used: The used share of the week's limit.
    /// - Returns: The reply.
    private static func reply(_ lines: [String], used: Double = 0.1) -> DirectReply {
        var reply = DirectReply(output: "")
        reply.lines = lines
        reply.usedShare = used
        reply.isComplete = true
        return reply
    }

    /// Runs a list against a stand-in.
    ///
    /// - Parameters:
    ///   - count: The names.
    ///   - root: The repository's folder.
    ///   - chunks: The most chunks.
    ///   - answer: Gives the reply to a call.
    /// - Returns: What happened.
    /// - Throws: An error of the run.
    private static func run(
        _ count: Int,
        in root: URL,
        chunks: Int? = nil,
        answer: @escaping @Sendable (_ lines: [String], _ call: Int) -> DirectReply
    ) async throws -> Log {
        let log = Log()
        let runner = DirectRunner(
            list: .missingNames,
            answers: DirectAnswers(list: .missingNames, root: root),
            hidden: hidden,
            instructionsVersion: 8,
            date: "2026-12-25",
            share: 0.80,
            callsAtOnce: 2,
            ask: { lines in
                answer(lines, log.add(call: lines))
            },
            report: { log.add(report: $0) }
        )
        try await runner.run(questions(count), count: chunks)
        return log
    }

    /// The saved lines.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The lines of every file.
    /// - Throws: An error when a file cannot be read.
    private static func saved(in root: URL) throws -> [String] {
        let answers = DirectAnswers(list: .missingNames, root: root)
        return try answers.files().flatMap { try answers.lines(of: $0) }
    }

    @Test
    internal func `REQ-GEN-12 a run asks every name with ten hidden ones and saves the answers`()
        async throws
    {
        let root = try TemporaryRoot()
        let log = try await Self.run(1_100, in: root.url) { lines, _ in
            Self.reply(lines.map(Self.answer))
        }
        #expect(log.calls.map(\.count).sorted() == [110, 510, 510])
        #expect(log.calls[0].contains("Balaaa | Kazakhstan"))
        let saved = try Self.saved(in: root.url)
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
        let log = try await Self.run(20, in: root.url) { lines, call in
            var answers = lines.map(Self.answer)
            if call == 1 {
                answers.removeAll { $0.hasPrefix("Balaaa") }
                answers.append(Self.answer("Balaab"))
                answers = answers.map { $0.hasPrefix("Balaac") ? "Balaac|ʁa|||" : $0 }
            }
            return Self.reply(answers)
        }
        let again = try #require(log.calls.dropFirst().first)
        #expect(again.map { String($0.prefix(6)) } == ["Balaaa", "Balaab", "Balaac"])
        #expect(try Self.saved(in: root.url).count == 20)
    }

    @Test
    internal func `P-GEN-13 a name without an answer after three tries is listed and not asked`()
        async throws
    {
        let root = try TemporaryRoot()
        let without = { @Sendable (lines: [String], _: Int) in
            Self.reply(lines.filter { !$0.hasPrefix("Balaaa") }.map(Self.answer))
        }
        let log = try await Self.run(20, in: root.url, answer: without)
        #expect(log.calls.count == PipelineConstants.directTries)
        #expect(try Self.saved(in: root.url).last == "Balaaa|?|||")
        let second = try await Self.run(20, in: root.url, answer: without)
        #expect(second.calls.isEmpty)
    }

    @Test
    internal func `REQ-GEN-12 a run stops at the share and goes on from there`() async throws {
        let root = try TemporaryRoot()
        let first = try await Self.run(1_500, in: root.url) { lines, _ in
            Self.reply(lines.map(Self.answer), used: 0.80)
        }
        #expect(first.calls.count == 1)
        #expect(first.last.contains("80% of the week used"))
        #expect(try Self.saved(in: root.url).count == 500)
        _ = try await Self.run(1_500, in: root.url) { lines, _ in
            Self.reply(lines.map(Self.answer))
        }
        #expect(try Self.saved(in: root.url).count == 1_500)
        #expect(Set(try Self.saved(in: root.url)).count == 1_500)
    }

    @Test
    internal func `REQ-GEN-12 a failed call and a reached limit stop the run and save nothing`()
        async throws
    {
        for isAtLimit in [false, true] {
            let root = try TemporaryRoot()
            let log = try await Self.run(1_500, in: root.url) { _, _ in
                var reply = DirectReply(output: "")
                reply.isAtLimit = isAtLimit
                return reply
            }
            #expect(log.calls.count == 1)
            #expect(try Self.saved(in: root.url).isEmpty)
            #expect(log.last.hasPrefix("stopped: "))
        }
    }

    @Test
    internal func `P-GEN-13 a chunk with too few close hidden names is not kept`() async throws {
        let root = try TemporaryRoot()
        let log = try await Self.run(20, in: root.url) { lines, _ in
            Self.reply(lines.map { "\($0.components(separatedBy: " | ")[0])|ˈtoʊtəl|||" })
        }
        #expect(try Self.saved(in: root.url).isEmpty)
        #expect(log.last.contains("only 0 hidden names"))
    }

    @Test
    internal func `REQ-GEN-12 --chunks ends a run early`() async throws {
        let root = try TemporaryRoot()
        _ = try await Self.run(1_500, in: root.url, chunks: 2) { lines, _ in
            Self.reply(lines.map(Self.answer))
        }
        #expect(try Self.saved(in: root.url).count == 1_000)
    }
}
