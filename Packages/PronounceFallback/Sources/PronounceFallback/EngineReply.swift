import PronounceKit

/// What an engine gives for a query (REQ-FB-1).
public enum EngineReply: Sendable, Hashable {
    /// An answer that could not be read, so the engine may be asked once more (REQ-FB-9).
    case invalid

    /// Nothing: a failure, a refusal, a timeout, or a query the engine does not take.
    case nothing

    /// An answer, which the engines' runner checks (`08` §1).
    case records([Record])
}
