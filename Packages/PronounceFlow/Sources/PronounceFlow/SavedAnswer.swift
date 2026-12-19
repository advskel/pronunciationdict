import PronounceFallback
import PronounceKit

/// A saved answer as step 6 reads it: the engines' answers, and every engine that was asked for
/// them, whether it answered or not (REQ-SAVE-1, REQ-USR-3, D-284).
internal struct SavedAnswer: Sendable, Hashable {
    /// The answers, in P-FB-3's order, an engine this build does not have last.
    internal let answers: [EngineAnswer]

    /// The engines that were asked; REQ-SAVE-2 asks only an engine that is not among them.
    internal let asked: Set<SourceCode>
}
