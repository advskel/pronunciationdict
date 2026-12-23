/// What the check of the descriptions did to the entries, for the report, and the corrections no
/// second reviewer has seen (REQ-REV-10, REQ-REV-12).
internal struct DescriptionOutcome: Sendable, Hashable {
    /// The descriptions a source confirmed, which lost their mark.
    internal var confirmed = 0

    /// The wrong ones replaced, the second reviewer agreeing.
    internal var corrected = 0

    /// The corrections the second reviewer turned down.
    internal var refused = 0

    /// The descriptions nothing settled, which keep their mark.
    internal var open = 0

    /// The descriptions the AI wrote that nobody was asked about.
    internal var unasked = 0

    /// The answers about a description that no entry has any more.
    internal var stale = 0

    /// The corrections to be asked of a second reviewer, most popular first.
    internal var proposals: [ReviewProposal] = []

    /// The report's line.
    internal var reportLine: String {
        "- Descriptions the AI wrote (REQ-REV-12, D-444): \(confirmed) confirmed by a source, so "
            + "without a mark; \(corrected) corrected; \(proposals.count) corrections waiting for "
            + "a second reviewer, and \(refused) turned down; \(open) that nothing settled; "
            + "\(unasked) still to be asked; answers about a description that is gone: \(stale)"
    }
}
