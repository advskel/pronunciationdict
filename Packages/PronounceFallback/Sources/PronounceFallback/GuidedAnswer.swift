import FoundationModels

/// The shape Apple's on-phone model fills through guided generation: the American IPA and the
/// kind, with no original language (REQ-FB-3, D-263).
@available(iOS 26, macOS 26, *)
@Generable
internal struct GuidedAnswer {
    /// The American pronunciation.
    @Guide(description: "How most Americans say it, in IPA, with only the symbols listed")
    internal var ipa: String

    /// What the query names.
    @Guide(description: "What it names")
    internal var kind: GuidedKind

    /// The answer as the engine reads it.
    internal var answer: AppleModelAnswer {
        let named = kind.kindAndContext
        return AppleModelAnswer(ipa: ipa, kind: named.kind, context: named.context)
    }
}
