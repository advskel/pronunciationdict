#if DEBUG
    import PronounceFlow
    import PronounceKit
    import SwiftUI

    /// The Speech check, in a Debug build only: table 6.1's 20 words and table 8.2's examples,
    /// each with its IPA, its speech forms, and a Listen button through the same converter and
    /// player as a card, so that REQ-UI-21's test can be repeated after an iOS update
    /// (REQ-UI-31, D-341).
    internal struct SpeechCheckScreen: View {
        /// The player, shared by every window (D-340).
        @Environment(SpeechPlayer.self)
        private var speech

        /// The screen.
        internal var body: some View {
            List(SpeechCheck.items, id: \.self) { item in
                HStack {
                    VStack(alignment: .leading) {
                        Text(verbatim: item.spelling)
                            .font(.headline)
                        Text(verbatim: item.ipa.text)
                        Text(verbatim: item.speechForms)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        speech.speak(item.ipa, spelling: item.spelling)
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
            .navigationTitle(Text(DisplayTexts.speechCheck))
        }
    }
#endif
