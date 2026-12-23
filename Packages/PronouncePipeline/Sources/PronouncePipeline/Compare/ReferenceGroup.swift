import PronounceKit

/// The sounds a reference gives one use of a headword, or all of its uses.
internal struct ReferenceGroup: Sendable {
    /// What the sounds are for; empty when the reference does not say.
    internal let labels: Set<ReferenceLabel>

    /// The whole sounds read, in the reference's order.
    internal let sounds: [AmericanIPA]

    /// The parts of speech among the labels.
    internal var partsOfSpeech: Set<PronunciationTag> {
        Set(
            labels.compactMap { label in
                if case .partOfSpeech(let tag) = label { tag } else { nil }
            })
    }
}
