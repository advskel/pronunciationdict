import PronounceKit

/// A pronunciation of ours, in one meaning, that the first reviewer doubts or is far from
/// (REQ-REV-14), with what the second reviewer is asked about it (REQ-REV-15).
internal struct SoundDoubt: Sendable {
    /// The meaning's place in its group's own order.
    internal let place: Int

    /// The meaning's entry.
    internal let entry: Entry

    /// The sources of the pronunciation.
    internal let sources: [SourceCode]

    /// Whether the meaning has another American pronunciation, so that this one can go.
    internal let hasOthers: Bool

    /// The question.
    internal let question: SoundQuestion

    /// Whether the second reviewer is asked: not about what the override list gives, nor, when the
    /// first reviewer is only far from it, about what `PipelineConstants.handChecked` gives, where
    /// the pilot found as many changes for the worse as for the better.
    internal var isAsked: Bool {
        !sources.contains(.override)
            && (question.proposed == nil
                || PipelineConstants.handChecked.isDisjoint(with: sources))
    }

    /// The change that both reviewers' answers ask for.
    ///
    /// - Parameter answer: The second reviewer's answer.
    /// - Returns: The change; nil when ours is right, or when no two agree on what is.
    internal func change(by answer: SoundAnswer) -> ReviewChange? {
        let ours = question.doubted
        guard !answer.right.contains(ours) else {
            return nil
        }
        if let proposed = question.proposed {
            return answer.right.contains(proposed)
                ? .replacement(place: place, ipa: ours, other: proposed) : nil
        }
        if hasOthers {
            return .removal(place: place, ipa: ours)
        }
        // The meaning's only pronunciation gives way to one that another meaning has.
        return answer.right.first.map { .replacement(place: place, ipa: ours, other: $0) }
    }
}
