import PronounceKit

/// The values of `docs/spec/00-parameters.md` that PronounceFallback uses, each cited by its ID
/// (REQ-ARCH-6).
internal enum FallbackConstants {
    /// P-FB-1: the longest query given to a model, in characters as a reader sees them.
    ///
    /// It is written here only: the search field reads it through `Fallback.longestQuery`
    /// (REQ-ARCH-6, D-276).
    internal static let longestQuery = 64

    /// P-CONF-8: the confidence of the small model's pronunciation alone, measured (D-306).
    internal static let smallModelConfidence = 0.65

    /// REQ-FB-9: how many more times an engine is asked after an invalid answer.
    internal static let retries = 1

    /// P-CONF-8: the confidence of Apple's on-phone model's pronunciation alone.
    internal static let appleModelConfidence = 0.10

    /// P-CONF-7: the confidence of a pronunciation the small model and Apple's on-phone model
    /// agree on.
    internal static let agreedConfidence = 0.80

    /// P-FB-2: the time Apple's on-phone model has for its whole answer, REQ-FB-9's retry
    /// included (D-266, D-273).
    internal static let appleModelTimeLimit = Duration.seconds(appleModelSeconds)

    /// P-FB-2: Apple's on-phone model's time limit, in seconds.
    internal static let appleModelSeconds = 10

    /// P-FB-6: how many of its likeliest choices Apple's on-phone model samples from on
    /// REQ-FB-9's retry (D-265).
    internal static let appleModelRetryChoices = 20

    /// P-FB-6: the fixed seed of Apple's on-phone model's sampled retry, so it too gives the
    /// same answer every time (D-265).
    internal static let appleModelRetrySeed: UInt64 = 42

    /// P-FB-7: the most tokens Apple's on-phone model may write for one answer: an answer is
    /// one IPA string and a kind, so a longer one is runaway text, cut short within P-FB-2
    /// (D-266, D-276).
    internal static let appleModelResponseTokens = 200

    /// P-FB-8: Apple's on-phone model's source code, as saved answers keep it (D-267, D-284).
    ///
    /// It is never shown: the card names the engine in words.
    internal static let appleModelSource = SourceCode(rawValue: "apple-model")

    /// P-FB-8: the small model's source code, as saved answers keep it (D-259, D-284).
    ///
    /// It is never shown: the card names the engine in words.
    internal static let smallModelSource = SourceCode(rawValue: "small-model")
}
