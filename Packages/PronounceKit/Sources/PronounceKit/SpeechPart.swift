/// One part of a spelling and the speech form the voice says for it (REQ-SPK-2).
public struct SpeechPart: Sendable, Hashable {
    /// The part's range in the spelling.
    public let range: Range<String.Index>

    /// The speech form of the IPA words the part carries.
    public let speechForm: String
}
