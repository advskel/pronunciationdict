import PronounceKit

/// The values of `docs/spec/00-parameters.md` that PronounceFallback uses, each cited by its ID
/// (REQ-ARCH-6).
internal enum FallbackConstants {
    /// P-FB-1: the longest query given to a model, in characters as a reader sees them.
    internal static let longestQuery = 64

    /// P-CONF-8: the confidence of the small model's pronunciation alone.
    internal static let smallModelConfidence = 0.25

    /// REQ-FB-9: how many more times an engine is asked after an invalid answer.
    internal static let retries = 1

    /// The small model's source code (D-259).
    ///
    /// It is never shown: the card names the engine in words.
    internal static let smallModelSource = SourceCode(rawValue: "small-model")
}
