import Foundation

/// Asks a list by direct calls until its end, a number of chunks, or a share of the week's limit;
/// a bad call or chunk does not end it (REQ-GEN-12, D-502, D-519).
internal struct DirectRunner: Sendable {
    /// Asks some lines and gives the reply.
    internal typealias Ask =
        @Sendable (_ lines: [String]) async throws(PipelineError) -> DirectReply

    /// Asks some lines with the list's instructions and gives the reply.
    internal typealias Call =
        @Sendable (_ lines: [String], _ instructions: String)
        async throws(PipelineError) -> DirectReply

    /// How a chunk ended.
    private enum Ending: Sendable {
        /// Its answers are good.
        case kept(DirectChunk)

        /// Nothing of it is kept, for a reason, with more lines to print about it; whether every
        /// call of it gave an answer.
        case aside(String, details: [String], isFinished: Bool)

        /// Nothing of it is kept, since a filter of the model's refused it.
        case refused(String)

        /// No further call can be made, for a reason, so the run stops.
        case atLimit(String)
    }

    /// What a chunk gave, with the used share of the limit that its last call told.
    private struct Outcome: Sendable {
        /// Its names, by the first and the last.
        let span: String

        /// How it ended.
        let ending: Ending

        /// The used share.
        let usedShare: Double?
    }

    /// The digits of a name's hash that choose its hidden names.
    private static let placeDigits = 4

    /// The base in which a hash is written.
    private static let hexadecimal = 16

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

    /// The used share of the week's limit at which the run stops; nil when API credits pay, whose
    /// budget the calls themselves keep (REQ-GEN-16).
    internal let share: Double?

    /// The calls at once.
    internal let callsAtOnce: Int

    /// What stops the run from outside, and tells the chunks under way that it stops.
    internal let stop: DirectStop

    /// Makes a call.
    internal let ask: Ask

    /// Waits some seconds before a failed call is made again; a stop cuts it short.
    internal let pause: @Sendable (_ seconds: Int) async -> Void

    /// Says what happened.
    internal let report: @Sendable (String) -> Void

    /// Is told the lines of each call of a chunk whose answers are wrong, so that they are not
    /// taken again from what was paid for (REQ-GEN-16).
    internal var forget: @Sendable (_ calls: [[String]]) async -> Void = { _ in
        // The plan's calls are not kept.
    }

    /// A number that is the same for a name in every run.
    ///
    /// - Parameter name: The name.
    /// - Returns: The number, from the beginning of the name's hash.
    private static func place(of name: String) -> Int {
        Int(Fetcher.sha256(of: Data(name.utf8)).prefix(placeDigits), radix: hexadecimal) ?? 0
    }

    /// How a chunk ends whose call gave no whole answer.
    ///
    /// - Parameter reply: The call's reply.
    /// - Returns: The ending.
    private static func ending(of reply: DirectReply) -> Ending {
        let reason = "a call gave no answer: \(reply.failure ?? "no reason told")"
        if reply.isAtLimit {
            return .atLimit(reply.haltReason ?? "the limit is reached")
        }
        return reply.isRefused
            ? .refused(reason) : .aside(reason, details: [], isFinished: false)
    }

    /// Asks the names that no file has yet, in the list's order, or once more those that were
    /// asked and have no answer.
    ///
    /// The first chunk goes alone, so that a limit already used up costs one call.
    ///
    /// - Parameters:
    ///   - questions: The list.
    ///   - count: The most chunks, or nil for all.
    ///   - isLastAsking: Whether to ask those without an answer.
    /// - Throws: `PipelineError` when a file cannot be read.
    internal func run(_ questions: [DirectQuestion], count: Int?, isLastAsking: Bool)
        async throws(PipelineError)
    {
        if let removed = try answers.removeUnlogged() {
            report("\(removed) had no line in the log: removed, and its names are asked again")
        }
        let left = try left(of: questions, isLastAsking: isLastAsking)
        report("\(list.rawValue): \(left.count) of \(questions.count) names to ask")
        var waiting = chunks(of: left, count: count)[...]
        // A chunk gets its number when it is saved, so that no failure leaves a gap.
        var number = try answers.nextNumber()
        var tally = DirectTally()
        await withTaskGroup(of: Result<Outcome, PipelineError>.self) { group in
            var running = 0
            var room = 1
            while true {
                while !stop.isStopping, running < room, let chunk = waiting.popFirst() {
                    running += 1
                    group.addTask {
                        do throws(PipelineError) {
                            return .success(try await finish(chunk))
                        } catch {
                            return .failure(error)
                        }
                    }
                }
                guard let result = await group.next() else {
                    return
                }
                running -= 1
                room = callsAtOnce
                noteInterrupt(in: &tally)
                do throws(PipelineError) {
                    try note(try result.get(), number: &number, tally: &tally)
                } catch {
                    // The calls under way end first, and keep what they have.
                    tally.stop(error.description)
                }
                if tally.stopReason != nil {
                    stop.stop()
                }
            }
        }
        noteInterrupt(in: &tally)
        reportEnd(tally)
    }

    /// The names of a list that a run asks.
    ///
    /// - Parameters:
    ///   - questions: The list.
    ///   - isLastAsking: Whether to ask those without an answer.
    /// - Returns: The names, in the list's order.
    /// - Throws: `PipelineError` when a file cannot be read.
    private func left(of questions: [DirectQuestion], isLastAsking: Bool) throws(PipelineError)
        -> [DirectQuestion]
    {
        let known = isLastAsking ? try answers.unansweredNames() : try answers.askedNames()
        return questions.filter { known.contains(ExactText($0.name)) == isLastAsking }
    }

    /// The lines of the first call of each chunk that a run would make.
    ///
    /// - Parameters:
    ///   - questions: The list.
    ///   - count: The most chunks, or nil for all.
    ///   - isLastAsking: Whether to ask those without an answer.
    /// - Returns: The lines, by chunk.
    /// - Throws: `PipelineError` when a file cannot be read.
    internal func calls(_ questions: [DirectQuestion], count: Int?, isLastAsking: Bool)
        throws(PipelineError) -> [[String]]
    {
        chunks(of: try left(of: questions, isLastAsking: isLastAsking), count: count)
            .map { $0.open.map(\.text) }
    }

    /// Parts the names into chunks.
    ///
    /// Each chunk's hidden names are chosen by its place in the run, counted on from the files
    /// already saved, so that chunks differ. When API credits pay, they are chosen by the first
    /// name instead, so that a run that goes on asks the very questions that were paid for.
    ///
    /// - Parameters:
    ///   - names: The names to ask.
    ///   - count: The most chunks, or nil for all.
    /// - Returns: The chunks, in the names' order.
    private func chunks(of names: [DirectQuestion], count: Int?) -> [DirectChunk] {
        let saved = answers.files().count
        let starts = Array(stride(from: 0, to: names.count, by: list.linesPerCall))
        return starts.prefix(count ?? starts.count).enumerated().map { place, start in
            DirectChunk(
                questions: Array(names[start..<min(start + list.linesPerCall, names.count)]),
                hidden: hiddenNames(
                    at: share == nil ? Self.place(of: names[start].name) : saved + place))
        }
    }

    /// The hidden names of a chunk, others for each.
    ///
    /// - Parameter place: The chunk's place.
    /// - Returns: P-GEN-13's number of them.
    private func hiddenNames(at place: Int) -> [HiddenName] {
        let count = min(PipelineConstants.directHiddenPerCall, hidden.count)
        return (0..<count).map { hidden[(place * count + $0) % hidden.count] }
    }

    /// Makes a signal the reason of the stop, unless there is one already.
    ///
    /// - Parameter tally: The run's counts.
    private func noteInterrupt(in tally: inout DirectTally) {
        if stop.isInterrupted {
            tally.stop("a signal asked for it")
        }
    }

    /// Reports the chunks put aside, then why the run ended.
    ///
    /// - Parameter tally: The run's counts.
    private func reportEnd(_ tally: DirectTally) {
        if !tally.aside.isEmpty {
            report("put aside, to be asked in the next run: \(tally.aside.count) chunks")
            for chunk in tally.aside {
                report("  \(chunk)")
            }
        }
        report(tally.stopReason.map { "stopped: \($0)" } ?? "done")
    }

    /// Reports a chunk, saves and logs it when it is good, and counts it.
    ///
    /// - Parameters:
    ///   - outcome: What it gave.
    ///   - number: The next number, which a saved chunk takes.
    ///   - tally: The run's counts.
    /// - Throws: `PipelineError.writeFailed`.
    private func note(_ outcome: Outcome, number: inout Int, tally: inout DirectTally)
        throws(PipelineError)
    {
        let used =
            share == nil
            ? "" : "; " + (outcome.usedShare.map(DirectTally.text) ?? "no used share told")
        var isFinished = true
        switch outcome.ending {
        case .kept(let chunk):
            let hash = try answers.save(chunk, number: number)
            let line = logLine(chunk, number: number, hash: hash, usedShare: outcome.usedShare)
            try answers.log(line)
            // Only now: a file whose line could not be written is written over by the next chunk.
            number += 1
            tally.countKept()
            report(
                "\(line.chunk): \(line.kept) kept, \(line.noNames) no name, "
                    + "\(line.unanswered) without an answer, "
                    + "\(line.closeHidden) of \(line.hidden) hidden names close\(used)")

        case .aside(let reason, let details, let allAnswered):
            isFinished = allAnswered
            report("put aside, \(outcome.span): \(reason)\(used)")
            for detail in details {
                report("  \(detail)")
            }
            tally.countAside("\(outcome.span): \(reason)")

        case .refused(let reason):
            isFinished = false
            report("put aside, \(outcome.span): \(reason)\(used)")
            tally.countRefused("\(outcome.span): \(reason)")

        case .atLimit(let reason):
            isFinished = false
            tally.stop(reason)
        }
        if let share {
            tally.countShare(outcome.usedShare, mark: share, isFinished: isFinished)
        }
    }

    /// The log's line of a chunk.
    ///
    /// - Parameters:
    ///   - chunk: The chunk.
    ///   - number: Its number.
    ///   - hash: The hash of its file.
    ///   - usedShare: The used share of the limit that its last call told.
    /// - Returns: The line.
    private func logLine(
        _ chunk: DirectChunk, number: Int, hash: String, usedShare: Double?
    ) -> DirectLogLine {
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
            closeHidden: chunk.closeHidden,
            usedShare: usedShare)
    }

    /// Asks a chunk up to P-GEN-13's times, each time what is still missing.
    ///
    /// - Parameter chunk: The chunk.
    /// - Returns: How it ended.
    /// - Throws: `PipelineError` when a call cannot be started.
    private func finish(_ chunk: DirectChunk) async throws(PipelineError) -> Outcome {
        var chunk = chunk
        var usedShare: Double?
        var asked: [[String]] = []
        for _ in 0..<PipelineConstants.directTries where !chunk.open.isEmpty {
            asked.append(chunk.open.map(\.text))
            let reply = try await reply(to: chunk.open.map(\.text))
            usedShare = reply.usedShare ?? usedShare
            guard reply.isComplete else {
                return Outcome(
                    span: chunk.span, ending: Self.ending(of: reply), usedShare: usedShare)
            }
            chunk.take(reply.lines)
        }
        let needed = min(list.fewestClose, chunk.hidden.count)
        guard chunk.closeHidden >= needed else {
            await forget(asked)
            let reason = "only \(chunk.closeHidden) of \(chunk.hidden.count) hidden names close"
            return Outcome(
                span: chunk.span,
                ending: .aside(reason, details: chunk.hiddenAnswers, isFinished: true),
                usedShare: usedShare)
        }
        return Outcome(span: chunk.span, ending: .kept(chunk), usedShare: usedShare)
    }

    /// Makes a call, and makes it again after each pause of P-GEN-13 while it gives no whole
    /// answer; not at a reached limit, nor once the run stops (D-519).
    ///
    /// - Parameter lines: The lines to ask.
    /// - Returns: The last call's reply, with the last used share told.
    /// - Throws: `PipelineError` when a call cannot be started.
    private func reply(to lines: [String]) async throws(PipelineError) -> DirectReply {
        var reply = try await ask(lines)
        for seconds in PipelineConstants.directPauses {
            guard !reply.isComplete, !reply.isAtLimit, !reply.isRefused, !stop.isStopping else {
                break
            }
            await pause(seconds)
            guard !stop.isStopping else {
                break
            }
            let usedShare = reply.usedShare
            reply = try await ask(lines)
            reply.usedShare = reply.usedShare ?? usedShare
        }
        return reply
    }
}
