import PronounceKit

/// What came of asking one engine that was available (REQ-SAVE-1, D-284).
///
/// A saved answer keeps every engine that was asked, whether it answered or not, so that only an
/// engine that was unavailable then is asked later (REQ-SAVE-2).
public struct EngineAsk: Sendable, Hashable {
    /// The engine that was asked.
    public let source: SourceCode

    /// Its checked answer, or nil when it gave nothing within its time limit.
    public let answer: EngineAnswer?

    /// Makes the outcome of an ask.
    ///
    /// - Parameters:
    ///   - source: The engine that was asked.
    ///   - answer: Its checked answer, or nil for nothing.
    public init(source: SourceCode, answer: EngineAnswer?) {
        self.source = source
        self.answer = answer
    }
}
