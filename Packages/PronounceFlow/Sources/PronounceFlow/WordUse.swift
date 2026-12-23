import PronounceKit

/// One use of a word that is said its own way: its parts of speech and, in a few words, which use
/// it is (REQ-ENT-5, REQ-UI-10, D-430, D-440).
public struct WordUse: Sendable, Hashable {
    /// The parts of speech.
    public let sense: [PronunciationTag]

    /// What tells the use from the word's others, such as "fish"; nil when no source says.
    public let explainer: String?

    /// Whether the AI wrote the explainer, which is marked wherever it shows (D-406).
    public let isExplainerFromAI: Bool

    /// Makes a use.
    ///
    /// - Parameters:
    ///   - sense: The parts of speech.
    ///   - explainer: What tells the use from the others, if a source says.
    ///   - isExplainerFromAI: Whether the AI wrote it.
    public init(
        sense: [PronunciationTag], explainer: String? = nil, isExplainerFromAI: Bool = false
    ) {
        self.sense = sense
        self.explainer = explainer
        self.isExplainerFromAI = isExplainerFromAI
    }
}
