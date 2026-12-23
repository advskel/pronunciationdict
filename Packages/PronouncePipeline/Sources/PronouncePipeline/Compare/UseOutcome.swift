import PronounceKit

/// Whether our cards tell the noun's sound of a word from the verb's, as a reference does
/// (REQ-EVAL-7, REQ-ENT-5).
internal enum UseOutcome: Hashable, Sendable {
    /// Both uses have their sound, on an entry for that use; the value says whether the
    /// reference's first use comes first with us too.
    case bothRight(startsAlike: Bool)

    /// We show both sounds, but an entry does not say which use it is for.
    case notSplit

    /// We do not show one of the sounds.
    case soundMissing

    /// We show both sounds, and one stands on an entry for other uses only.
    case wrongUse

    /// Compares a row that gives the noun one sound and the verb another.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - shown: Our sounds, first to last.
    /// - Returns: The outcome, or nil when the row does not give the two apart, their first
    ///   sounds are the same or close, or we have no plain word.
    internal static func of(_ row: ReferenceRow, against shown: [ShownSound]) -> Self? {
        let noun = row.groups.first { group in
            group.partsOfSpeech.contains(.noun) && !group.partsOfSpeech.contains(.verb)
        }
        let verb = row.groups.first { group in
            group.partsOfSpeech.contains(.verb) && !group.partsOfSpeech.contains(.noun)
        }
        let words = shown.filter { $0.entry.kind == .word && $0.entry.isPlain }
        guard let noun, let verb, let first = words.first, let nounSound = noun.sounds.first,
            let verbSound = verb.sounds.first, !isNear(nounSound, verbSound)
        else {
            return nil
        }
        let nounWords = entries(of: noun, among: words)
        let verbWords = entries(of: verb, among: words)
        guard !nounWords.isEmpty, !verbWords.isEmpty else {
            return .soundMissing
        }
        let nounUses = Set(nounWords.flatMap(spokenUses))
        let verbUses = Set(verbWords.flatMap(spokenUses))
        if nounUses.contains(.noun), verbUses.contains(.verb) {
            let isNounFirst = row.groups.firstIndex { $0.partsOfSpeech.contains(.noun) } == 0
            return .bothRight(
                startsAlike: spokenUses(of: first.entry).contains(isNounFirst ? .noun : .verb))
        }
        return nounUses.isEmpty || verbUses.isEmpty ? .notSplit : .wrongUse
    }

    /// Our entries that have one of a group's sounds.
    ///
    /// - Parameters:
    ///   - group: The group.
    ///   - words: Our sounds of the plain word.
    /// - Returns: The entries, one for each such sound.
    private static func entries(of group: ReferenceGroup, among words: [ShownSound]) -> [Entry] {
        words.filter { word in group.sounds.contains { isNear($0, word.form) } }.map(\.entry)
    }

    /// An entry's uses, a verb's forms counting as the verb.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The parts of speech.
    private static func spokenUses(of entry: Entry) -> Set<PronunciationTag> {
        let verbForms: Set<PronunciationTag> = [.past, .pastParticiple, .present]
        return Set(entry.sense.map { verbForms.contains($0) ? .verb : $0 })
    }

    /// Whether two sounds are the same or close, so that they do not tell two uses apart.
    ///
    /// - Parameters:
    ///   - first: One sound.
    ///   - second: Another.
    /// - Returns: True when they are.
    private static func isNear(_ first: AmericanIPA, _ second: AmericanIPA) -> Bool {
        let score = PronunciationScore(
            answer: SoundsAlike.form(of: first), accepted: [SoundsAlike.form(of: second)])
        return score.distance <= .oneOff
    }
}
