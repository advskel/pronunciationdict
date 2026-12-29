/// What the review's last step did (REQ-REV-12, REQ-OUT-2).
internal struct ReviewCounts: Sendable, Hashable {
    /// How many spellings an accepted answer covers.
    internal var covered = 0

    /// How many spellings have only answers about entries that have changed since.
    internal var stale = 0

    /// How many changes were made, by what they are.
    internal var made: [String: Int] = [:]

    /// How many changes the second reviewer turned down.
    internal var refused = 0

    /// How many changes no second reviewer was asked about yet.
    internal var waiting = 0

    /// How many agreed changes could not be made (REQ-ENT-2).
    internal var impossible = 0

    /// How many answers for names from around the world have the spelling of a name that the review
    /// had made already, which stays as it is (REQ-REV-17).
    internal var namesKnown = 0

    /// How many uses of split words have nothing that tells them from the others (REQ-REV-13).
    internal var unexplained = 0
}
