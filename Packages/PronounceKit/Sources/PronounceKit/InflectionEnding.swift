/// An ending that inflection takes off a word and puts back as a sound (REQ-WF-1, REQ-WF-2).
public enum InflectionEnding: Sendable, Hashable {
    /// -ing.
    case ing

    /// A past: -d, -ed, or -ied.
    case past

    /// A plural or possessive: -s, -es, -ies, 's, or s'.
    case plural

    /// The ending's sound after a base's last phoneme (REQ-WF-2).
    ///
    /// - Parameter last: The last phoneme of the base's pronunciation.
    /// - Returns: The ending's phonemes.
    internal func sound(after last: String) -> [IPAToken] {
        switch self {
        case .plural:
            if KitConstants.sibilants.contains(last) {
                return [.phoneme("ɪ"), .phoneme("z")]
            }
            return KitConstants.voicelessBeforePlural.contains(last)
                ? [.phoneme("s")] : [.phoneme("z")]

        case .past:
            if KitConstants.alveolarStops.contains(last) {
                return [.phoneme("ɪ"), .phoneme("d")]
            }
            return KitConstants.voicelessBeforePast.contains(last)
                ? [.phoneme("t")] : [.phoneme("d")]

        case .ing:
            return [.phoneme("ɪ"), .phoneme("ŋ")]
        }
    }
}
