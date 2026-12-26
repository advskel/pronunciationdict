/// Asks a list by direct calls until its end, a number of chunks, or a share of the week's limit
/// (REQ-GEN-12, D-502).
internal struct DirectRunner: Sendable {
    /// Asks some lines and gives the reply.
    internal typealias Ask =
        @Sendable (_ lines: [String]) async throws(PipelineError) -> DirectReply

    /// How a chunk ended.
    private enum Ending: Sendable {
        /// Its answers are good.
        case kept(DirectChunk)

        /// Its hidden names were wrong too often, so nothing of it is kept.
        case rejected(close: Int)

        /// A call failed or a limit is reached, so the run stops.
        case stopped(String)
    }

    /// What a chunk gave, with the used share of the limit that its last call told.
    private struct Outcome: Sendable {
        /// Its number.
        let number: Int

        /// How it ended.
        let ending: Ending

        /// The used share.
        let usedShare: Double?
    }

    /// The list.
    internal let list: DirectList

    /// Where the answers go.
    internal let answers: DirectAnswers

    /// The hidden names to choose from.
    internal let hidden: [HiddenName]

    /// The version of the instructions, for the log.
    internal let instructionsVersion: Int

    /// The date, for the log.
    internal let date: String

    /// The used share of the week's limit at which the run stops.
    internal let share: Double

    /// The calls at once.
    internal let callsAtOnce: Int

    /// Makes a call.
    internal let ask: Ask

    /// Says what happened.
    internal let report: @Sendable (String) -> Void

    /// Asks the names that have no answer yet, in the list's order.
    ///
    /// The first chunk goes alone, so that a limit already used up costs one call.
    ///
    /// - Parameters:
    ///   - questions: The list.
    ///   - count: The most chunks, or nil for all.
    /// - Throws: `PipelineError` when a file cannot be read or written.
    internal func run(_ questions: [DirectQuestion], count: Int?) async throws(PipelineError) {
        let done = try answers.askedNames()
        let left = questions.filter { !done.contains(ExactText($0.name)) }
        var starts = Array(stride(from: 0, to: left.count, by: list.linesPerCall))
        report("\(list.rawValue): \(left.count) of \(questions.count) names to ask")
        starts = Array(starts.prefix(count ?? starts.count))
        let first = try answers.nextNumber()
        let chunks = starts.enumerated().map { place, start in
            (
                number: first + place,
                chunk: DirectChunk(
                    questions: Array(left[start..<min(start + list.linesPerCall, left.count)]),
                    hidden: hiddenNames(for: first + place))
            )
        }
        var waiting = chunks[...]
        var stop: String?
        let outcome = await withTaskGroup(
            of: Result<Outcome, PipelineError>.self, returning: Result<Void, PipelineError>.self
        ) { group in
            var running = 0
            var room = 1
            while true {
                while stop == nil, running < room, let next = waiting.popFirst() {
                    running += 1
                    group.addTask {
                        do throws(PipelineError) {
                            return .success(try await finish(next.chunk, number: next.number))
                        } catch {
                            return .failure(error)
                        }
                    }
                }
                guard let result = await group.next() else {
                    return .success(())
                }
                running -= 1
                room = callsAtOnce
                do throws(PipelineError) {
                    stop = try note(try result.get()) ?? stop
                } catch {
                    // The calls under way end first, and keep what they have.
                    stop = stop ?? error.description
                }
            }
        }
        try outcome.get()
        report(stop.map { "stopped: \($0)" } ?? "done")
    }

    /// The hidden names of a chunk, others for each, the same whenever it is asked.
    ///
    /// - Parameter number: The chunk's number.
    /// - Returns: P-GEN-13's number of them.
    private func hiddenNames(for number: Int) -> [HiddenName] {
        let count = min(PipelineConstants.directHiddenPerCall, hidden.count)
        return (0..<count).map { hidden[(number * count + $0) % hidden.count] }
    }

    /// Reports a chunk and logs it.
    ///
    /// - Parameter outcome: What it gave.
    /// - Returns: Why the run stops, or nil when it goes on.
    /// - Throws: `PipelineError.writeFailed`.
    private func note(_ outcome: Outcome) throws(PipelineError) -> String? {
        let used = outcome.usedShare.map { "\(Int(($0 * 100).rounded()))% of the week used" } ?? ""
        switch outcome.ending {
        case .kept(let chunk):
            let line = logLine(
                chunk, number: outcome.number, hash: try answers.save(chunk, number: outcome.number)
            )
            try answers.log(line)
            report(
                "\(line.chunk): \(line.kept) kept, \(line.noNames) no name, "
                    + "\(line.unanswered) without an answer, "
                    + "\(line.closeHidden) of \(line.hidden) hidden names close; \(used)")

        case .rejected(let close):
            return "a chunk had only \(close) hidden names close (P-GEN-13); nothing of it is kept"

        case .stopped(let reason):
            return reason
        }
        guard let usedShare = outcome.usedShare, usedShare >= share else {
            return nil
        }
        return "the share of the week's limit is reached, \(used)"
    }

    /// The log's line of a chunk.
    ///
    /// - Parameters:
    ///   - chunk: The chunk.
    ///   - number: Its number.
    ///   - hash: The hash of its file.
    /// - Returns: The line.
    private func logLine(_ chunk: DirectChunk, number: Int, hash: String) -> DirectLogLine {
        DirectLogLine(
            chunk: answers.name(of: number),
            model: list.model,
            effort: list.effort,
            instructions: instructionsVersion,
            date: date,
            asked: chunk.questions.count,
            kept: chunk.kept.count - chunk.noNames,
            noNames: chunk.noNames,
            unanswered: chunk.unanswered.count,
            sha256: hash,
            hidden: chunk.hidden.count,
            closeHidden: chunk.closeHidden)
    }

    /// Asks a chunk up to P-GEN-13's times, each time what is still missing.
    ///
    /// - Parameters:
    ///   - chunk: The chunk.
    ///   - number: Its number.
    /// - Returns: How it ended.
    /// - Throws: `PipelineError` when a call cannot be started.
    private func finish(_ chunk: DirectChunk, number: Int) async throws(PipelineError) -> Outcome {
        var chunk = chunk
        var usedShare: Double?
        for _ in 0..<PipelineConstants.directTries where !chunk.open.isEmpty {
            let reply = try await ask(chunk.open.map(\.text))
            usedShare = reply.usedShare ?? usedShare
            guard reply.isComplete else {
                return Outcome(
                    number: number,
                    ending: .stopped(
                        reply.isAtLimit ? "the limit is reached" : "a call gave no answer"),
                    usedShare: usedShare)
            }
            chunk.take(reply.lines)
        }
        let needed = min(list.fewestClose, chunk.hidden.count)
        guard chunk.closeHidden >= needed else {
            return Outcome(
                number: number, ending: .rejected(close: chunk.closeHidden), usedShare: usedShare)
        }
        return Outcome(number: number, ending: .kept(chunk), usedShare: usedShare)
    }
}
