/// What the review's step did, and what it is still to be asked (REQ-REV-1, REQ-REV-4, REQ-OUT-2).
internal struct SenseOutcome: Sendable, Hashable {
    /// The words no accepted answer covers, the most popular first.
    internal var questions: [SenseQuestion] = []

    /// The lines whose answer is certain, to hide among them (REQ-REV-2).
    internal var controls: [SenseControl] = []

    /// How many words became an entry for each use.
    internal var split = 0

    /// How many words an answer left whole.
    internal var whole = 0

    /// How many sounds the answers name that their word has no more.
    internal var staleSounds = 0
}
