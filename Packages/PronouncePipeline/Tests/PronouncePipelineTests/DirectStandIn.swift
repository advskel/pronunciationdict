import Foundation

@testable import PronouncePipeline

/// A run of direct calls against a stand-in for the model (REQ-GEN-12).
internal struct DirectStandIn {
    /// The letters of the names.
    private static let alphabet = Array("abcdefghijklmnopqrstuvwxyz")

    /// The hidden names of a run that asks for no other number.
    private static let hiddenCount = 10

    /// The used share a call tells in most tests.
    private static let lowShare = 0.1

    /// The used share at which the runs stop.
    private static let share = 0.80

    /// The instructions' version, for the log.
    private static let version = 8

    /// Ten names whose sound is known, all said alike.
    internal static let hidden = hidden(hiddenCount)

    /// The most chunks.
    internal var chunks: Int?

    /// Whether the names without an answer are asked once more.
    internal var isLastAsking = false

    /// The calls at once.
    internal var callsAtOnce = 2

    /// The hidden names.
    internal var hidden = Self.hidden

    /// What may stop the run.
    internal var stop = DirectStop()

    /// Names whose sound is known, all said alike.
    ///
    /// - Parameter count: How many.
    /// - Returns: The names.
    internal static func hidden(_ count: Int) -> [HiddenName] {
        (0..<count).map { place in
            HiddenName(
                question: DirectQuestion(name: "Peabod\(letters(place))", hint: ""),
                accepted: ["ˈpibədi"])
        }
    }

    /// A name's ending, made of letters so that each name has its own search key.
    ///
    /// - Parameter number: A number.
    /// - Returns: Three letters.
    internal static func letters(_ number: Int) -> String {
        let size = alphabet.count
        return String(
            [number / (size * size), number / size % size, number % size].map { alphabet[$0] })
    }

    /// Some names to ask.
    ///
    /// - Parameter count: How many.
    /// - Returns: The names, each with a country.
    internal static func questions(_ count: Int) -> [DirectQuestion] {
        (0..<count).map { DirectQuestion(name: "Bal\(letters($0))", hint: "Kazakhstan") }
    }

    /// A right answer to a line.
    ///
    /// - Parameter line: The line asked.
    /// - Returns: The answer.
    internal static func answer(_ line: String) -> String {
        let name = line.components(separatedBy: " | ")[0]
        return "\(name)|\(name.hasPrefix("Peabod") ? "ˈpibədi" : "ˈbɑlɡən")|||"
    }

    /// A complete reply that tells a low share.
    ///
    /// - Parameter lines: Its lines.
    /// - Returns: The reply.
    internal static func reply(_ lines: [String]) -> DirectReply {
        reply(lines, used: lowShare)
    }

    /// A complete reply.
    ///
    /// - Parameters:
    ///   - lines: Its lines.
    ///   - used: The used share of the week's limit, or nil when the call does not tell it.
    /// - Returns: The reply.
    internal static func reply(_ lines: [String], used: Double?) -> DirectReply {
        var reply = DirectReply(output: "")
        reply.lines = lines
        reply.usedShare = used
        reply.isComplete = true
        return reply
    }

    /// The saved lines.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The lines of every file.
    /// - Throws: An error when a file cannot be read.
    internal static func saved(in root: URL) throws -> [String] {
        let answers = DirectAnswers(list: .missingNames, root: root)
        return try answers.files().flatMap { try answers.lines(of: $0) }
    }

    /// A wrong answer to a line, valid in its form.
    ///
    /// - Parameter line: The line asked.
    /// - Returns: The answer.
    internal static func wrong(_ line: String) -> String {
        "\(line.components(separatedBy: " | ")[0])|ˈtoʊtəl|||"
    }

    /// A reply of a call that failed.
    ///
    /// - Parameter reason: Why.
    /// - Returns: The reply.
    internal static func failed(_ reason: String) -> DirectReply {
        var reply = DirectReply(output: "")
        reply.failure = reason
        return reply
    }

    /// A reply of a call that failed for a reason of no interest.
    ///
    /// - Returns: The reply.
    internal static func failed() -> DirectReply {
        failed("exit status 1, no error output")
    }

    /// Runs a list against a stand-in.
    ///
    /// - Parameters:
    ///   - count: The names.
    ///   - root: The repository's folder.
    ///   - answer: Gives the reply to a call.
    /// - Returns: What happened.
    /// - Throws: An error of the run.
    internal func run(
        _ count: Int,
        in root: URL,
        answer: @escaping @Sendable (_ lines: [String], _ call: Int) -> DirectReply
    ) async throws -> DirectRunLog {
        let log = DirectRunLog()
        let runner = DirectRunner(
            list: .missingNames,
            answers: DirectAnswers(list: .missingNames, root: root),
            hidden: hidden,
            instructionsVersion: Self.version,
            date: "2026-12-25",
            share: Self.share,
            callsAtOnce: callsAtOnce,
            stop: stop,
            ask: { lines in answer(lines, log.add(call: lines)) },
            pause: { log.add(pause: $0) },
            report: { log.add(report: $0) }
        )
        try await runner.run(Self.questions(count), count: chunks, isLastAsking: isLastAsking)
        return log
    }
}
