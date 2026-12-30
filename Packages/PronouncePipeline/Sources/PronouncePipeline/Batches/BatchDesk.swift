import Foundation

/// Gathers the calls of a run into batches, sends them within a budget, and gives each call its
/// answer (REQ-GEN-16, D-532).
///
/// Every batch and every result is on the disk before it is used, so that a run that was ended goes
/// on with what was paid for. Nothing is sent that could cost more than the budget has left.
internal actor BatchDesk {
    /// Waits some seconds.
    internal typealias Wait = @Sendable (_ seconds: Int) async -> Void

    /// What the server is asked.
    private let server: BatchServer

    /// The files.
    private let ledger: BatchLedger

    /// The most that all batches together may cost, in dollars, those of earlier runs included.
    private let budget: Double

    /// What stops the run from outside.
    private let stop: DirectStop

    /// Waits.
    private let wait: Wait

    /// Says what happened.
    private let report: @Sendable (String) -> Void

    /// The good answers and the refusals, by their calls' names, with their batches' IDs.
    private var replies: [String: (batchID: String, reply: DirectReply)]

    /// The batches without results.
    private var open: [BatchRecord]

    /// The IDs of every batch.
    private var ids: Set<String>

    /// The batch whose making had no answer.
    private var unsure: BatchRecord?

    /// What the results have cost, in dollars.
    private var spent: Double

    /// The calls to send.
    private var queue: [BatchCall] = []

    /// Who waits for each call.
    private var waiting: [String: [CheckedContinuation<DirectReply, Never>]] = [:]

    /// Why nothing more is sent or waited for.
    private var haltReason: String?

    /// The failed requests since the last good one.
    private var failures = 0

    /// Whether `work()` runs.
    private var isWorking = false

    /// The most that the batches under way may still cost, in dollars.
    private var reserved: Double { open.map(\.estimate).reduce(0, +) }

    /// Reads the files.
    ///
    /// - Parameters:
    ///   - server: What the server is asked.
    ///   - ledger: The files.
    ///   - budget: The most that all batches together may cost, in dollars.
    ///   - stop: What stops the run from outside.
    ///   - wait: Waits some seconds.
    ///   - report: Says what happened.
    /// - Throws: `PipelineError.unreadableFile`.
    internal init(
        server: BatchServer,
        ledger: BatchLedger,
        budget: Double,
        stop: DirectStop,
        wait: @escaping Wait,
        report: @escaping @Sendable (String) -> Void
    ) throws(PipelineError) {
        let contents = try ledger.read()
        self.server = server
        self.ledger = ledger
        self.budget = budget
        self.stop = stop
        self.wait = wait
        self.report = report
        replies = contents.replies
        open = contents.open
        ids = contents.ids
        unsure = contents.sending
        spent = contents.spent
    }

    /// An amount in words.
    ///
    /// - Parameter dollars: The amount.
    /// - Returns: Such as `$12.30`.
    internal static func text(_ dollars: Double) -> String {
        "$" + String(format: "%.2f", dollars)
    }

    /// Asks a call: takes its answer from an earlier batch, or waits for the batch it goes into.
    ///
    /// - Parameter call: The call.
    /// - Returns: The reply.
    internal func ask(_ call: BatchCall) async -> DirectReply {
        if let kept = replies[call.key] {
            return kept.reply
        }
        if let haltReason {
            return DirectReply(haltReason: haltReason)
        }
        return await withCheckedContinuation { continuation in
            let isUnderWay =
                waiting[call.key] != nil || open.contains { $0.keys.contains(call.key) }
            waiting[call.key, default: []].append(continuation)
            // Also one that the batch without an answer has: `settle()` takes it out again.
            if !isUnderWay {
                queue.append(call)
            }
            if !isWorking {
                isWorking = true
                Task { await work() }
            }
        }
    }

    /// Lets the answers to some calls not be taken again, since they were wrong.
    ///
    /// - Parameter calls: The calls.
    internal func forget(_ calls: [BatchCall]) {
        for call in calls {
            guard let kept = replies.removeValue(forKey: call.key) else {
                continue
            }
            do {
                try ledger.forget(call.key, of: kept.batchID)
            } catch {
                halt(error.description)
            }
        }
    }

    /// Sends what is asked and collects the answers, until nobody waits.
    private func work() async {
        while !waiting.isEmpty {
            await wait(PipelineConstants.batchGatherSeconds)
            if stop.isInterrupted {
                halt("a signal asked for it; the batches sent go on, and the next run takes them")
                break
            }
            await settle()
            await send()
            for batch in open where haltReason == nil {
                await collect(batch)
            }
            if !waiting.isEmpty {
                await wait(PipelineConstants.batchPollSeconds)
            }
        }
        isWorking = false
    }

    /// Finds out whether the server has the batch whose making had no answer.
    private func settle() async {
        guard let record = unsure, haltReason == nil else {
            return
        }
        do throws(BatchError) {
            let found = try await server.recent().first { state in
                BatchServer.isID(state.batchID) && !ids.contains(state.batchID)
                    && record.mayBe(state)
            }
            failures = 0
            unsure = nil
            if let found {
                keep(record, as: found.batchID)
                queue.removeAll { record.keys.contains($0.key) }
            } else {
                ledger.endSending()
            }
        } catch {
            note(error)
        }
    }

    /// Sends the calls asked, as many as the budget has room for.
    private func send() async {
        guard haltReason == nil, unsure == nil, !queue.isEmpty else {
            return
        }
        var calls: [BatchCall] = []
        var estimate = 0.0
        for call in queue where spent + reserved + estimate + call.estimate <= budget {
            calls.append(call)
            estimate += call.estimate
        }
        guard !calls.isEmpty else {
            // What is under way may cost less than it is taken to.
            if open.isEmpty {
                halt(
                    "the budget of \(Self.text(budget)) has no room for another call, "
                        + "\(Self.text(spent)) spent")
            }
            return
        }
        let keys = Set(calls.map(\.key))
        queue.removeAll { keys.contains($0.key) }
        let record = BatchRecord(
            batchID: nil, keys: calls.map(\.key), estimate: estimate, sent: Date())
        do {
            try ledger.begin(record)
        } catch {
            halt(error.description)
            return
        }
        do throws(BatchError) {
            let state = try await server.make(calls)
            guard BatchServer.isID(state.batchID) else {
                throw .unclear("the batch has an ID that cannot be used")
            }
            failures = 0
            keep(record, as: state.batchID)
        } catch {
            queue = calls + queue
            if case .unclear = error {
                unsure = record
            } else {
                ledger.endSending()
            }
            note(error)
        }
    }

    /// Notes a batch that the server has.
    ///
    /// - Parameters:
    ///   - record: The batch.
    ///   - batchID: Its ID.
    private func keep(_ record: BatchRecord, as batchID: String) {
        var record = record
        record.batchID = batchID
        ids.insert(batchID)
        open.append(record)
        do {
            try ledger.add(record)
        } catch {
            halt(error.description)
        }
        report(
            "\(batchID): \(record.keys.count) calls sent, at most \(Self.text(record.estimate)); "
                + "\(Self.text(spent)) of \(Self.text(budget)) spent")
    }

    /// Takes the results of a batch when it has ended.
    ///
    /// - Parameter record: The batch.
    private func collect(_ record: BatchRecord) async {
        guard let batchID = record.batchID else {
            return
        }
        let data: Data
        do throws(BatchError) {
            guard try await server.state(of: batchID).isEnded else {
                failures = 0
                return
            }
            data = try await server.results(of: batchID)
            failures = 0
        } catch {
            note(error)
            return
        }
        guard let results = try? BatchResult.list(data) else {
            note(.unclear("the results of \(batchID) cannot be read"))
            return
        }
        do {
            try ledger.save(data, of: batchID)
        } catch {
            halt(error.description)
            return
        }
        open.removeAll { $0.batchID == batchID }
        take(results, of: record, batchID: batchID)
    }

    /// Gives the calls of a batch their replies.
    ///
    /// - Parameters:
    ///   - results: The results.
    ///   - record: The batch.
    ///   - batchID: Its ID.
    private func take(_ results: [BatchResult], of record: BatchRecord, batchID: String) {
        let cost = results.map(\.cost).reduce(0, +)
        spent += cost
        var left = Set(record.keys)
        var answered = 0
        for result in results {
            left.remove(result.customId)
            let reply = result.reply
            answered += reply.isComplete ? 1 : 0
            if reply.isComplete || reply.isRefused {
                replies[result.customId] = (batchID, reply)
            }
            answer(result.customId, reply)
        }
        for key in left {
            answer(key, DirectReply(failure: "the batch has no result for the call"))
        }
        report(
            "\(batchID): ended, \(answered) of \(record.keys.count) calls answered for "
                + "\(Self.text(cost)); \(Self.text(spent)) of \(Self.text(budget)) spent")
    }

    /// Gives a call's reply to who waits for it.
    ///
    /// - Parameters:
    ///   - key: The call's name.
    ///   - reply: The reply.
    private func answer(_ key: String, _ reply: DirectReply) {
        for continuation in waiting.removeValue(forKey: key) ?? [] {
            continuation.resume(returning: reply)
        }
    }

    /// Notes a failed request: the run ends at once when the server refuses it, and after
    /// P-GEN-15's number in a row otherwise.
    ///
    /// - Parameter error: What went wrong.
    private func note(_ error: BatchError) {
        failures += 1
        if case .refused(let reason) = error {
            halt("the server refused: \(reason)")
        } else if failures >= PipelineConstants.batchMostFailures {
            halt("\(failures) requests in a row failed, the last one: \(error.reason)")
        } else if failures == 1 {
            report("a request failed and is made again: \(error.reason)")
        }
    }

    /// Ends the run: everyone who waits is told, and nobody waits any more.
    ///
    /// - Parameter reason: Why.
    private func halt(_ reason: String) {
        haltReason = haltReason ?? reason
        queue = []
        for key in Array(waiting.keys) {
            answer(key, DirectReply(haltReason: haltReason ?? reason))
        }
    }

    /// Has nothing to clean up: `work()` keeps the desk until nobody waits.
    deinit {
        // Nothing.
    }
}
