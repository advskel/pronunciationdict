/// A change that one reviewer proposed, to be asked of a second one, who is shown both versions
/// without being told which is today's (REQ-REV-10).
///
/// Every list that can change an entry gives its changes in this one form: the build writes those
/// no second reviewer has seen as lines of `looks`, and asks `LookAnswers` about the others.
internal struct ReviewProposal: Codable, Hashable, Sendable {
    /// What names the change for good: a hash of its list, what it is about, and both versions.
    ///
    /// An accepted look holds only while this is the same.
    internal var identity: String {
        ChunkSeed.digits(
            of: [list, subject, basis ?? about, today, proposed].joined(separator: "\u{1F}"),
            count: PipelineConstants.lookDigits)
    }

    /// The list whose answer proposed it.
    internal let list: String

    /// The spelling.
    internal let subject: String

    /// What the second reviewer needs to know to choose: the question, and the meanings, sounds, or
    /// evidence it is about, in one line without a vertical bar.
    internal let about: String

    /// Today's version, in words.
    internal let today: String

    /// The version proposed, in words.
    internal let proposed: String

    /// The popularity of the spelling: the most popular are asked first.
    internal let popularity: Int

    /// What stands for `about` in the identity, where `about` tells more than the change depends
    /// on, such as the descriptions of other meanings; nil when it is `about` itself.
    internal var basis: String?

    /// Changes in the order they are asked: the most popular first, then in code-point order.
    ///
    /// - Parameter proposals: The changes.
    /// - Returns: The changes, in order.
    internal static func inOrder(_ proposals: [Self]) -> [Self] {
        // The identity, a hash, is made once for each.
        let named = proposals.map { (proposal: $0, name: "\($0.subject)\t\($0.identity)") }
        let ordered = named.sorted { one, other in
            one.proposal.popularity == other.proposal.popularity
                ? one.name.precedesInCodePoints(other.name)
                : one.proposal.popularity > other.proposal.popularity
        }
        return ordered.map(\.proposal)
    }
}
