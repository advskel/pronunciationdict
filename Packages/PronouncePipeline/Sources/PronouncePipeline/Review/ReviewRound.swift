/// Which question about a spelling a line asks (REQ-REV-5, REQ-REV-7).
internal enum ReviewRound: Sendable {
    /// The first question once more, after what its answer changed (D-458).
    case again

    /// The first as its line was headed before: by a spelling that few type, such as *re-sign*, or
    /// that no card shows any more (D-457).
    case earlier

    /// The first: all that the app shows of the spelling.
    case first

    /// How its one meaning is said, asked of a reviewer who is not shown ours (D-456).
    case heard
}
