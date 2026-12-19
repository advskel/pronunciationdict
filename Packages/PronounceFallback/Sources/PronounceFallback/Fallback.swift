import PronounceKit

/// The engines, asked together when the dictionary has no entry (`07` §1 step 7, §4), and how
/// their answers become entries.
public struct Fallback: Sendable {
    /// The way the runner waits, for an engine's time limit: the system's clock in the app, a
    /// test's own in tests, so that no test waits on real time (REQ-DEV-5).
    public typealias Sleeper = @Sendable (Duration) async throws -> Void

    /// P-FB-1: the longest query given to a model, in characters as a reader sees them.
    ///
    /// The search field holds no more (REQ-FLOW-2); it reads the value here, where the rule is
    /// (REQ-ARCH-6, D-276).
    public static let longestQuery = FallbackConstants.longestQuery

    /// The engines, in P-FB-3's order.
    public let engines: [any FallbackEngine]

    /// Waits for an engine's time limit.
    private let sleep: Sleeper

    /// Makes the runner.
    ///
    /// - Parameters:
    ///   - engines: The engines, in P-FB-3's order: the small model first.
    ///   - sleep: Waits for a duration, or throws when cancelled; by default on the system's
    ///     clock.
    public init(
        engines: [any FallbackEngine],
        sleep: @escaping Sleeper = { try await ContinuousClock().sleep(for: $0) }
    ) {
        self.engines = engines
        self.sleep = sleep
    }

    /// The engines the app ships, in P-FB-3's order: the small model, then Apple's on-phone
    /// model where P-FB-4 allows it (REQ-FB-2, REQ-FB-3).
    ///
    /// - Parameter includingAppleModel: Whether P-FB-4 allows Apple's on-phone model: in a
    ///   Debug build, not in a Release build until the evaluation passes it.
    /// - Returns: The runner.
    public static func onPhone(includingAppleModel: Bool) -> Self {
        Self(engines: [SmallModelEngine()] + (includingAppleModel ? [AppleModelEngine()] : []))
    }

    /// An engine's checked answer: asked once, then once more after an invalid answer
    /// (REQ-FB-9).
    ///
    /// - Parameters:
    ///   - engine: The engine.
    ///   - query: The query.
    /// - Returns: The checked records; none for nothing.
    private static func checkedReply(of engine: any FallbackEngine, to query: String) async
        -> [Record]
    {
        for attempt in 0...FallbackConstants.retries {
            guard !Task.isCancelled else {
                return []
            }
            switch await engine.reply(to: query, attempt: attempt) {
            case .nothing:
                return []

            case .invalid:
                continue

            case .records(let records):
                // An answer that fails `08` §1 is discarded (REQ-FB-9).
                if let checked = try? AnswerCheck.check(records, query: query) {
                    return checked
                }
            }
        }
        return []
    }

    /// An engine's checked answer within its time limit, the retry included (P-FB-2, D-266):
    /// when the time is up first, the ask is cancelled and the answer is nothing.
    ///
    /// - Parameters:
    ///   - engine: The engine.
    ///   - query: The query.
    /// - Returns: The checked records; none for nothing.
    private func limitedReply(of engine: any FallbackEngine, to query: String) async -> [Record] {
        guard let limit = engine.timeLimit else {
            return await Self.checkedReply(of: engine, to: query)
        }
        let race = FirstResult<[Record]>()
        return await withCheckedContinuation { continuation in
            race.start(continuation)
            let work = Task {
                race.finish(with: await Self.checkedReply(of: engine, to: query))
            }
            let timer = Task { [sleep] in
                do {
                    try await sleep(limit)
                } catch {
                    return
                }
                work.cancel()
                race.finish(with: [])
            }
            race.onFinish { timer.cancel() }
        }
    }

    /// What comes of asking one engine, when it is available (REQ-FB-5, D-284).
    ///
    /// - Parameters:
    ///   - engine: The engine.
    ///   - query: The query.
    /// - Returns: The ask, with the engine's answer or none; nil when the engine is unavailable,
    ///   so it was not asked.
    private func ask(of engine: any FallbackEngine, to query: String) async -> EngineAsk? {
        guard await engine.isAvailable() else {
            return nil
        }
        let records = await limitedReply(of: engine, to: query)
        guard !records.isEmpty else {
            return EngineAsk(source: engine.source, answer: nil)
        }
        let answer = EngineAnswer(
            source: engine.source, confidence: engine.confidence, records: records)
        return EngineAsk(source: engine.source, answer: answer)
    }

    /// Asks every available engine at once, and tells of each as it finishes, with its answer
    /// or none (REQ-FB-5, REQ-FB-6, REQ-FB-9, D-284).
    ///
    /// The small model's answer shows at once and Apple's joins it later (REQ-FB-6). The asks go
    /// on when the one reading them stops: an answer still saves (D-270). They run off the
    /// caller's actor (REQ-ARCH-5).
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - skipping: Engines not to ask, such as those asked before (REQ-SAVE-2).
    /// - Returns: One ask for each engine that was available, as it finishes; none when the
    ///   query is longer than P-FB-1.
    public func askStream(for query: String, skipping: Set<SourceCode> = [])
        -> AsyncStream<EngineAsk>
    {
        let (stream, continuation) = AsyncStream.makeStream(of: EngineAsk.self)
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        // P-FB-1: a longer query goes to no engine.
        guard !trimmed.isEmpty, trimmed.count <= FallbackConstants.longestQuery else {
            continuation.finish()
            return stream
        }
        let asked = engines.filter { !skipping.contains($0.source) }
        Task { @concurrent in
            await withTaskGroup(of: Void.self) { group in
                for engine in asked {
                    group.addTask {
                        if let ask = await ask(of: engine, to: trimmed) {
                            continuation.yield(ask)
                        }
                    }
                }
            }
            continuation.finish()
        }
        return stream
    }

    /// Asks every available engine and waits for all of them (REQ-FB-1, REQ-FB-5, REQ-FB-9).
    ///
    /// An unavailable engine is skipped silently; an invalid answer is discarded and the engine
    /// asked once more, never twice.
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - skipping: Engines not to ask, such as those asked before (REQ-SAVE-2).
    /// - Returns: The checked answers, in P-FB-3's order; none when no engine answered or the
    ///   query is longer than P-FB-1.
    public func answers(for query: String, skipping: Set<SourceCode> = []) async
        -> [EngineAnswer]
    {
        var answers: [EngineAnswer] = []
        for await ask in askStream(for: query, skipping: skipping) {
            if let answer = ask.answer {
                answers.append(answer)
            }
        }
        return ordered(answers)
    }

    /// Answers in P-FB-3's order, an engine no longer shipped last.
    ///
    /// - Parameter answers: The answers.
    /// - Returns: The answers in the engines' order.
    public func ordered(_ answers: [EngineAnswer]) -> [EngineAnswer] {
        let order = engines.map(\.source)
        let sorted = answers.enumerated().sorted { lhs, rhs in
            let left = order.firstIndex(of: lhs.element.source) ?? order.count
            let right = order.firstIndex(of: rhs.element.source) ?? order.count
            return (left, lhs.offset) < (right, rhs.offset)
        }
        return sorted.map(\.element)
    }

    /// Has every engine get ready for a query that may come within seconds, as the user starts
    /// typing (REQ-FB-11, D-273).
    ///
    /// It runs off the caller's actor: a model's loading never holds the screen (REQ-ARCH-5).
    @concurrent
    public func prewarm() async {
        for engine in engines {
            await engine.prewarm()
        }
    }

    /// Whether an engine that is not among those given is available now (REQ-SAVE-2, D-284).
    ///
    /// The check runs off the caller's actor (REQ-ARCH-5).
    ///
    /// - Parameter asked: The engines that were asked before, whether they answered or not.
    /// - Returns: True when some other engine is available now; false when there is none, or
    ///   none is available.
    @concurrent
    public func hasNewEngine(besides asked: Set<SourceCode>) async -> Bool {
        for engine in engines where !asked.contains(engine.source) {
            if await engine.isAvailable() {
                return true
            }
        }
        return false
    }

    /// An engine's confidence alone (P-CONF-8), for an answer read back from the phone.
    ///
    /// - Parameter source: The engine's source code.
    /// - Returns: Its confidence; the lowest of P-CONF-8 for an engine no longer shipped.
    public func confidence(of source: SourceCode) -> Double {
        engines.first { $0.source == source }?.confidence
            ?? min(FallbackConstants.smallModelConfidence, FallbackConstants.appleModelConfidence)
    }
}
