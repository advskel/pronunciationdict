/// How fast the Listen button speaks, the user's choice in Settings (REQ-UI-33, P-UI-6, D-528).
public enum SpeechSpeed: String, Sendable {
    /// The voice's own speed.
    case fast = "3"

    /// A little slower than the voice's own speed, until the user chooses another.
    case normal = "2"

    /// Between the slowest and the normal speed.
    case slow = "1"

    /// As slow as the voice can speak, to hear each sound.
    case slowest = "0"

    /// The speeds in the order in which Settings lists them, the slowest first.
    public static let choices: [Self] = [.slowest, .slow, .normal, .fast]

    /// The rate as the system's voice takes it (P-UI-6).
    internal var rate: Float {
        switch self {
        case .slowest:
            FlowConstants.slowestSpeechRate

        case .slow:
            FlowConstants.slowSpeechRate

        case .normal:
            FlowConstants.normalSpeechRate

        case .fast:
            FlowConstants.fastSpeechRate
        }
    }
}
