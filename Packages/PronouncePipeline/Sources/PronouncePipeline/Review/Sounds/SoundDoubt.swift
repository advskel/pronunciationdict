import PronounceKit

/// A pronunciation of ours, in one meaning, that the first reviewer doubts, or says otherwise
/// (REQ-REV-14), with what the second reviewer is asked about it (REQ-REV-15).
internal struct SoundDoubt: Sendable {
    /// The meaning's place in its group's own order.
    internal let place: Int

    /// The meaning's entry.
    internal let entry: Entry

    /// The sources of the pronunciation.
    internal let sources: [SourceCode]

    /// The meaning's American sounds, its first one first, as the cards tell them apart; this one
    /// can go when there is another.
    internal let sounds: [String]

    /// The question.
    internal let question: SoundQuestion

    /// The place of the pronunciation among the meaning's.
    internal var order: Int { sounds.firstIndex(of: question.doubted) ?? 0 }

    /// Whether the second reviewer is asked: not about what the override list gives, nor, when the
    /// first reviewer only says it otherwise, about what `PipelineConstants.handChecked` gives,
    /// where the pilot found as many changes for the worse as for the better.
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
        if sounds.count > 1 {
            return .removal(place: place, ipa: ours)
        }
        // The meaning's only pronunciation gives way to one that another meaning has.
        return answer.right.first.map { .replacement(place: place, ipa: ours, other: $0) }
    }
}
