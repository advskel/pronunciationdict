import Observation
import PronounceKit

/// Speaks a card's American English pronunciation when its Listen button is tapped, one at a
/// time, shared by every window (`06` §6, D-340).
@MainActor
@Observable
public final class SpeechPlayer {
    /// The voice that speaks.
    private let voice: any SpeechVoice

    /// Makes a player that speaks through a voice.
    ///
    /// - Parameter voice: The system's voice, or a stand-in.
    public init(voice: any SpeechVoice) {
        self.voice = voice
    }

    /// Whether a pronunciation has a Listen button: it is American English and the phone has a
    /// US English voice (REQ-UI-22, REQ-UI-28, D-334).
    ///
    /// - Parameter ipa: The pronunciation's American form, nil for another language.
    /// - Returns: True when it can be spoken.
    public func canSpeak(_ ipa: AmericanIPA?) -> Bool {
        ipa != nil && voice.hasAmericanVoice
    }

    /// Speaks a pronunciation: the spelling, each word carrying its speech form.
    ///
    /// The parts pair as REQ-SPK-2 says (REQ-UI-28). Any word being said stops first, so a tap
    /// starts the tapped one from its start, on the same button too (REQ-UI-29).
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation's American form.
    ///   - spelling: The card's spelling.
    public func speak(_ ipa: AmericanIPA, spelling: String) {
        guard voice.hasAmericanVoice else {
            return
        }
        let parts = SpeechForm.parts(of: spelling, saying: ipa)
        guard !parts.isEmpty else {
            return
        }
        voice.stop()
        voice.speak(SpokenText(spelling: spelling, parts: parts))
    }

    /// Lets the player go with the app.
    deinit {
        // Nothing to release: the voice stops with its owner.
    }
}
