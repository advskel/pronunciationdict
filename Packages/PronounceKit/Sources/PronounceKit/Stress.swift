/// How strongly a syllable is stressed (REQ-IPA-1).
public enum Stress: Sendable, Hashable {
    /// Primary stress, written ˈ.
    case primary

    /// Secondary stress, written ˌ.
    case secondary

    /// No stress mark.
    case unstressed
}
