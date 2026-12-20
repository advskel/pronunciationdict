/// What speaks a `SpokenText`: the system's US English voice in the app (`SystemSpeechVoice`),
/// a stand-in in tests, so that they check what would be said without sound (D-340).
@MainActor
public protocol SpeechVoice: AnyObject {
    /// Whether the phone has a US English voice (P-ENT-4); without one no Listen button shows
    /// (REQ-UI-28).
    var hasAmericanVoice: Bool { get }

    /// Stops any word being said, at once.
    func stop()

    /// Says a text from its start.
    ///
    /// - Parameter text: The text, with each part's speech form.
    func speak(_ text: SpokenText)
}
