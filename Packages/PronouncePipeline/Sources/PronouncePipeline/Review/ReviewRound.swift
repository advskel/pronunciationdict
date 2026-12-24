/// Which question about a spelling a line asks (REQ-REV-5, REQ-REV-7).
internal enum ReviewRound: Sendable {
    /// The first question once more, after what its answer changed (D-458).
    case again

    /// The first: all that the app shows of the spelling.
    case first

    /// How its one meaning is said, asked of a reviewer who is not shown ours (D-456).
    case heard
}
