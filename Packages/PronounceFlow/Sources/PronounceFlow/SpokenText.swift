import PronounceKit

/// What the voice is given for one Listen tap: the card's spelling, each part carrying its
/// speech form (REQ-UI-28, REQ-SPK-2).
public struct SpokenText: Sendable, Hashable {
    /// The spelling, as the card shows it.
    public let spelling: String

    /// The parts of the spelling, each with the speech form the voice says for it.
    public let parts: [SpeechPart]

    /// Each part as text with its speech form, such as "Baton=ˌbæ.tən", for tests and logs.
    public var pairs: [String] {
        parts.map { "\(spelling[$0.range])=\($0.speechForm)" }
    }
}
