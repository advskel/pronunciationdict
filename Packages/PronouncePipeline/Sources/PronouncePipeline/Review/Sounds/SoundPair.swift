import PronounceKit

/// Two sounds of a meaning that both stay: ours, and the one of a reviewer who was not shown ours
/// (REQ-REV-15, REQ-REV-17, D-509, D-514).
internal struct SoundPair: Sendable, Hashable {
    /// Ours.
    internal let ours: String

    /// The reviewer's.
    internal let theirs: String

    /// Whether the reviewer's comes first.
    internal let isTheirsFirst: Bool

    /// How the meaning is written that they were said of.
    internal let spelling: String

    /// Puts both sounds into the entries of a spelling that begin with ours.
    ///
    /// It comes after every round of the review, whose questions show the sounds as they were. Each
    /// entry with the same guess gets both, so that no card is left with ours alone: the word
    /// *paloma* beside the name *Paloma*.
    ///
    /// - Parameters:
    ///   - pairs: The pairs, in the order they were found.
    ///   - entries: The spelling's entries.
    /// - Returns: The entries, in the same order.
    internal static func apply(_ pairs: [Self], to entries: [Entry]) -> [Entry] {
        let sounds = entries.flatMap(\.pronunciations)
        let open = pairs.filter { pair in
            // What a guide says of one who bears the name is no guess: *Dougherty*, DOH-er-tee.
            sounds.filter { $0.isSound(pair.ours) }.allSatisfy { $0.isGuessed || $0.isAnswer }
        }
        guard !open.isEmpty else {
            return entries
        }
        return entries.map { entry in
            guard let first = entry.firstSound, first.isGuessed || entry.kind == .name else {
                return entry
            }
            return open.filter { first.isSound($0.ours) && $0.holds(for: entry.spelling) }
                .reduce(entry) { (try? $0.with($1, from: entries)) ?? $0 }
        }
    }

    /// Whether they hold for another spelling of the same letters: not for one of more words or
    /// fewer, since *young man* is not said as the surname *Youngman* is (REQ-REV-5).
    ///
    /// Of two that a hyphen alone parts, the stress tells: *post-traumatic* is *posttraumatic*, but
    /// *to-dos* are no *todos*.
    ///
    /// - Parameter other: The other spelling.
    /// - Returns: True when it is said alike.
    private func holds(for other: String) -> Bool {
        let words = [spelling, other].map { $0.split(whereSeparator: \.isWhitespace).count }
        let hyphened = [spelling, other].map { $0.contains(where: SpellingKeys.isHyphen) }
        guard words[0] == words[1], hyphened[0] != hyphened[1] else {
            return words[0] == words[1]
        }
        guard let own = try? AmericanIPA(ours), let heard = try? AmericanIPA(theirs) else {
            return false
        }
        return PronunciationScore(answer: heard, accepted: [own]).hasRightStress
    }
}
