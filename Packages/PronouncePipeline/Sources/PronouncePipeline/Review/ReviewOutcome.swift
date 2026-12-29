import PronounceKit

/// What the review's last step made, and what is still to be asked (REQ-REV-5 to -15).
internal struct ReviewOutcome: Sendable, Hashable {
    /// The entries, in `sort` order; the merge takes them out once they are indexed.
    internal var entries: [Entry] = []

    /// What it did.
    internal var counts = ReviewCounts()

    /// The spellings with several meanings or sounds that no accepted answer covers, the most
    /// popular first.
    internal var orderLines: [OrderLine] = []

    /// The other spellings that no accepted answer covers, stage B first, each stage the most
    /// popular first (REQ-REV-7).
    internal var sayLines: [SayLine] = []

    /// The doubtful pronunciations that no second reviewer was asked about yet, the most popular
    /// first (REQ-REV-15).
    internal var soundLines: [SoundLine] = []

    /// The changes no second reviewer was asked about yet.
    internal var proposals: [ReviewProposal] = []

    /// The lines whose answer is certain (REQ-REV-11).
    internal var controls = ReviewControls()

    /// How far the reviewers' pronunciations are from ours (REQ-REV-14).
    internal var measure = SoundMeasure()

    /// The spelling of the meaning that two reviewers put first, by search key: what a suggestion
    /// shows (REQ-IDX-4, D-457).
    internal var leading: [String: String] = [:]

    /// The sounds that stay beside another in the spelling under review, by its search key, until
    /// its last round is done.
    internal var pairs: [String: [SoundPair]] = [:]

    /// How many changes and doubtful pronunciations no second reviewer was asked about yet.
    internal var openQuestions: Int { counts.waiting + soundLines.count }
}
