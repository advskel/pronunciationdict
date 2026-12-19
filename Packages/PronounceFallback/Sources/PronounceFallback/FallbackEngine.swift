import PronounceKit

/// A model that guesses a pronunciation the dictionary lacks (`07` §4).
///
/// Every engine has this one interface, and no error of an engine ever reaches the screen
/// (REQ-FB-1, REQ-UI-16).
public protocol FallbackEngine: Sendable {
    /// The engine's source code: a guess's sources are the engines that gave it (D-259).
    var source: SourceCode { get }

    /// The confidence of the engine's pronunciation when no other engine agrees (P-CONF-8).
    var confidence: Double { get }

    /// The time the engine has for its whole answer, REQ-FB-9's retry included (P-FB-2, D-266);
    /// nil for none.
    var timeLimit: Duration? { get }

    /// Whether the engine can answer now, checked at each lookup (REQ-FB-5).
    ///
    /// - Returns: True when it can.
    func isAvailable() async -> Bool

    /// Gets ready for a query that may come within seconds, as the user starts typing; an
    /// engine with nothing to load does nothing (REQ-FB-11, D-273).
    func prewarm() async

    /// Answers a query on a given attempt: the first, or REQ-FB-9's retry after an invalid
    /// answer, which an engine may ask differently (D-265).
    ///
    /// - Parameters:
    ///   - query: The query as typed, without spaces at its ends.
    ///   - attempt: 0 for the first ask, 1 for the retry.
    /// - Returns: The answer; every failure is `.nothing` or `.invalid` (REQ-FB-1).
    func reply(to query: String, attempt: Int) async -> EngineReply
}
