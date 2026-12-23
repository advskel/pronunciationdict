import PronounceKit

/// What a right answer to a hidden line of `order` or `say` says (REQ-REV-11).
internal struct HiddenAnswer: Codable, Hashable, Sendable {
    /// The sort of the line, such as a planted kind: a chunk hides as many of each.
    internal let sort: HiddenSort

    /// The place of the meaning with a planted mistake, which a fix must name; 0 for none.
    internal var flagged = 0

    /// The place of the meaning that comes first; 0 where nothing is asked of the order.
    internal var first = 0

    /// The sounds that belong to a meaning said as another use, by its place: the answer must give
    /// one of them back.
    internal var sounds: [String: [String]] = [:]

    /// The sound that several source families settle, which an answer must not doubt, and in `say`
    /// must come close to; empty for none.
    internal var settled = ""

    /// Whether an answer is right.
    ///
    /// - Parameter answer: The answer, already valid.
    /// - Returns: True when it is.
    internal func isMet(by answer: SpellingAnswer) -> Bool {
        switch sort {
        case .detail, .kind:
            answer.fixes.contains { $0.meaning == flagged }

        case .order:
            answer.order.first == first

        case .planted, .variants:
            // `SoundLine` judges these itself.
            false

        case .settled:
            answer.fixes.isEmpty && !answer.doubts.contains(settled) && isClose(answer.ipa)

        case .swapped:
            answer.sounds.contains { sounds[$0.key]?.contains($0.value) == true }
        }
    }

    /// Whether the pronunciation a reviewer gives is close to the settled one (P-EVAL-3).
    ///
    /// - Parameter ipa: The reviewer's, or nil when it is ours.
    /// - Returns: True when it is.
    private func isClose(_ ipa: String?) -> Bool {
        guard let theirs = ipa.flatMap({ try? AmericanIPA($0) }),
            let ours = try? AmericanIPA(settled)
        else {
            return ipa == nil
        }
        return PronunciationScore(answer: theirs, accepted: [ours]).isClose
    }
}
