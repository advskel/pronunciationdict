import PronounceFlow
import SwiftUI

/// The Listen button, a speaker icon named "Listen", on an American English pronunciation when the
/// phone has a US English voice; nothing moves while it plays (REQ-UI-22, REQ-UI-28, REQ-A11Y-4,
/// D-336).
internal struct ListenButton: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// The card's spelling, which the button speaks (REQ-UI-28).
    internal let spelling: String

    /// The player that speaks a pronunciation, shared by every window (D-340).
    @Environment(SpeechPlayer.self)
    private var speech

    /// The button, or nothing for a pronunciation that cannot be spoken.
    internal var body: some View {
        if let ipa = pronunciation.americanIPA, speech.canSpeak(ipa) {
            Button {
                speech.speak(ipa, spelling: spelling)
            } label: {
                Label {
                    Text(DisplayTexts.listen)
                } icon: {
                    Image(systemName: "speaker.wave.2")
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
        }
    }
}
