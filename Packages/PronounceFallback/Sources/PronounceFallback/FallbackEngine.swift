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

    /// Whether the engine can answer now, checked at each lookup (REQ-FB-5).
    ///
    /// - Returns: True when it can.
    func isAvailable() async -> Bool

    /// Answers a query.
    ///
    /// - Parameter query: The query as typed, without spaces at its ends.
    /// - Returns: The answer; every failure is `.nothing` or `.invalid` (REQ-FB-1).
    func reply(to query: String) async -> EngineReply
}
