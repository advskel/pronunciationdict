/// What became of a pronunciation of ours that the first reviewer doubts or says otherwise
/// (REQ-REV-14, REQ-REV-15).
internal enum SoundFate: String, Sendable, Hashable, CaseIterable {
    /// The reviewers find another sound right too, and more usual or nearer to the native one, so
    /// both are shown (D-509, D-514).
    case both = "both"

    /// Two reviewers agree that it is wrong, so it was left out or replaced.
    case changed = "changed"

    /// It is not asked about: the override list gives it, or a list its authors checked by hand.
    case notAsked = "not asked"

    /// The second reviewer finds it right, so it stays.
    case right = "right"

    /// The second reviewer finds it wrong too, but no two agree on what is right, or the change
    /// they agree on would break a rule, so it stays.
    case unsettled = "unsettled"

    /// No second reviewer has been asked yet, so it stays.
    case waiting = "waiting"
}
