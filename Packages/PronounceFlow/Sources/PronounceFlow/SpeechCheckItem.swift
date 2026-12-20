import PronounceKit

/// One word of the Speech check (REQ-UI-31).
public struct SpeechCheckItem: Sendable, Hashable {
    /// The spelling the voice is given.
    public let spelling: String

    /// Its pronunciation.
    public let ipa: AmericanIPA

    /// Its speech forms as the voice is given them, for the screen to show beside the word.
    public var speechForms: String {
        SpeechForm.words(of: ipa).joined(separator: " ")
    }
}
