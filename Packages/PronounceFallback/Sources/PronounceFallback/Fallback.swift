import PronounceKit

/// The engines, asked in turn when the dictionary has no entry (`07` §1 step 7, §4), and how
/// their answers become entries.
public struct Fallback: Sendable {
    /// The engines, in P-FB-3's order.
    public let engines: [any FallbackEngine]

    /// Makes the runner.
    ///
    /// - Parameter engines: The engines, in P-FB-3's order: the small model first.
    public init(engines: [any FallbackEngine]) {
        self.engines = engines
    }

    /// The engines the app ships: the small model alone until Apple's on-phone model is added
    /// (REQ-FB-2, P-FB-3).
    ///
    /// - Returns: The runner.
    public static func onPhone() -> Self {
        Self(engines: [SmallModelEngine()])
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
        for _ in 0...FallbackConstants.retries {
            switch await engine.reply(to: query) {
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

    /// Asks each available engine for an answer, in P-FB-3's order (REQ-FB-1, REQ-FB-5,
    /// REQ-FB-9).
    ///
    /// An unavailable engine is skipped silently; an invalid answer is discarded and the engine
    /// asked once more, never twice.
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - skipping: Engines not to ask, such as those that answered before (REQ-SAVE-2).
    /// - Returns: The checked answers, in P-FB-3's order; none when no engine answered or the
    ///   query is longer than P-FB-1.
    public func answers(for query: String, skipping: Set<SourceCode> = []) async
        -> [EngineAnswer]
    {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.count <= FallbackConstants.longestQuery else {
            return []
        }
        var answers: [EngineAnswer] = []
        for engine in engines where !skipping.contains(engine.source) {
            guard !Task.isCancelled else {
                return []
            }
            guard await engine.isAvailable() else {
                continue
            }
            let records = await Self.checkedReply(of: engine, to: trimmed)
            if !records.isEmpty {
                answers.append(
                    EngineAnswer(
                        source: engine.source, confidence: engine.confidence, records: records))
            }
        }
        return answers
    }

    /// The engines available now that are not among those given (REQ-SAVE-2).
    ///
    /// - Parameter answered: The engines that answered before.
    /// - Returns: Whether any engine is available now that did not answer.
    public func hasNewEngine(besides answered: Set<SourceCode>) async -> Bool {
        for engine in engines where !answered.contains(engine.source) {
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
        engines.first { $0.source == source }?.confidence ?? FallbackConstants.smallModelConfidence
    }
}
