import AVFAudio
import Foundation
import PronounceKit

/// The system's US English voice (P-ENT-4), speaking each word from its speech form.
///
/// It speaks at the rate that the user chose (REQ-UI-33), given each word's speech form as its IPA
/// (REQ-UI-28, D-333). Nothing leaves the phone (REQ-PRIV-2).
///
/// It plays when the phone is set to silent, lowering other apps' audio and pausing spoken
/// audio while it speaks, and gives the audio back when a word ends (REQ-UI-30, D-337).
@MainActor
public final class SystemSpeechVoice: SpeechVoice {
    /// The system's synthesizer.
    private let synthesizer = AVSpeechSynthesizer()

    /// Gives the audio back when a word ends; the synthesizer holds its delegate weakly.
    private let releaser = AudioReleaser()

    /// Whether the phone has a US English voice.
    public var hasAmericanVoice: Bool { Self.americanVoice() != nil }

    /// Makes the system's voice.
    public init() {
        synthesizer.delegate = releaser
    }

    /// The system's US English voice, if the phone has one.
    ///
    /// - Returns: The voice, or nil.
    private static func americanVoice() -> AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice(language: LanguageTag.americanEnglish.code)
    }

    /// Stops any word being said, at once (REQ-UI-29).
    public func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    /// Says a text, each part's speech form given as its IPA (REQ-SPK-2).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - speed: How fast.
    public func speak(_ text: SpokenText, at speed: SpeechSpeed) {
        guard let voice = Self.americanVoice() else {
            return
        }
        let attributed = NSMutableAttributedString(string: text.spelling)
        let key = NSAttributedString.Key(AVSpeechSynthesisIPANotationAttribute)
        for part in text.parts {
            attributed.addAttribute(
                key, value: part.speechForm, range: NSRange(part.range, in: text.spelling))
        }
        let utterance = AVSpeechUtterance(attributedString: attributed)
        utterance.voice = voice
        utterance.rate = speed.rate
        AudioSessionUse.begin()
        synthesizer.speak(utterance)
    }

    /// Lets the voice go with the app.
    deinit {
        // Nothing to release: the synthesizer stops with its owner.
    }
}
