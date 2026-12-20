import AVFAudio

/// The synthesizer's delegate, which gives the audio back once no word is being said
/// (REQ-UI-30, D-337).
internal final class AudioReleaser: NSObject, AVSpeechSynthesizerDelegate {
    // The delegate's signature names the word, which the release does not need.
    // swiftlint:disable unused_parameter
    /// A word finished.
    ///
    /// The word itself does not matter: the audio is given back when none is being said.
    ///
    /// - Parameters:
    ///   - synthesizer: The synthesizer.
    ///   - utterance: The word.
    nonisolated internal func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance
    ) {  // swiftlint:enable unused_parameter
        release(synthesizer)
    }

    // The delegate's signature names the word, which the release does not need.
    // swiftlint:disable unused_parameter
    /// A word was stopped.
    ///
    /// The word itself does not matter: the audio is given back when none is being said.
    ///
    /// - Parameters:
    ///   - synthesizer: The synthesizer.
    ///   - utterance: The word.
    nonisolated internal func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance
    ) {  // swiftlint:enable unused_parameter
        release(synthesizer)
    }

    /// Gives the audio back, unless a tap already started another word.
    ///
    /// - Parameter synthesizer: The synthesizer.
    nonisolated private func release(_ synthesizer: AVSpeechSynthesizer) {
        if !synthesizer.isSpeaking {
            AudioSessionUse.end()
        }
    }

    /// Lets the delegate go with its voice.
    deinit {
        // Nothing to release.
    }
}
