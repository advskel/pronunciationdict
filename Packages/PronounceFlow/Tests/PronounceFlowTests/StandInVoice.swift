@testable import PronounceFlow

/// A voice that says nothing and keeps what it was asked, in order (D-340).
@MainActor
internal final class StandInVoice: SpeechVoice {
    /// What it was asked: "stop", or "speak" and the text's pairs.
    internal private(set) var log: [String] = []

    /// The texts it was asked to say.
    internal private(set) var spoken: [SpokenText] = []

    /// How fast it was asked to say each.
    internal private(set) var speeds: [SpeechSpeed] = []

    /// Whether the phone it stands in for has a US English voice.
    internal var hasAmericanVoice: Bool

    /// Makes the stand-in.
    ///
    /// - Parameter hasAmericanVoice: Whether a US English voice is there.
    internal init(hasAmericanVoice: Bool) {
        self.hasAmericanVoice = hasAmericanVoice
    }

    /// Keeps a stop.
    internal func stop() {
        log.append("stop")
    }

    /// Keeps a text.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - speed: How fast.
    internal func speak(_ text: SpokenText, at speed: SpeechSpeed) {
        spoken.append(text)
        speeds.append(speed)
        log.append("speak " + text.pairs.joined(separator: " "))
    }

    /// Lets the stand-in go with its test.
    deinit {
        // Nothing to release.
    }
}
