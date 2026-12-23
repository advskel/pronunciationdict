import PronounceKit

/// A reference's row measured against the sounds we show (REQ-EVAL-7, REQ-REV-14).
internal struct ComparedRow: Sendable {
    /// The spelling, as the reference writes it.
    internal let spelling: String

    /// The spelling's search key.
    internal let key: String

    /// Whether every entry of ours was compared, and not only those of one person or place.
    internal let isWhole: Bool

    /// How far our first sound is from the reference's nearest.
    internal let first: SoundDistance

    /// How far the nearest of all the sounds we show is.
    internal let nearest: SoundDistance

    /// The kind of the entry whose sound comes first.
    internal let kind: EntryKind

    /// What supports our first sound.
    internal let support: SourceSupport

    /// The key's popularity (P-SRCH-7).
    internal let popularity: Int

    /// The sounds we show, first to last, each once.
    internal let shown: [String]

    /// The reference's sounds, in the form they are compared in.
    internal let sounds: [AmericanIPA]

    /// What a row with a sound for the noun and another for the verb says of our cards.
    internal let uses: UseOutcome?

    /// Whether one source family alone, not the AI answers, gives our first sound.
    internal var hasOneFamily: Bool {
        if case .oneFamily = support { true } else { false }
    }

    /// Measures a row.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - shown: The sounds compared, first to last.
    ///   - isWhole: Whether they are all of ours for the spelling.
    ///   - popularity: The key's popularity.
    /// - Returns: The measure, or nil when either side has no sound.
    internal static func measuring(
        _ row: ReferenceRow, against shown: [ShownSound], isWhole: Bool, popularity: Int
    ) -> Self? {
        let accepted = row.sounds.map(SoundsAlike.form)
        guard let shownFirst = shown.first, !accepted.isEmpty else {
            return nil
        }
        let distances = shown.map { sound in
            PronunciationScore(answer: sound.form, accepted: accepted).distance
        }
        var texts: [String] = []
        for sound in shown where !texts.contains(sound.text) {
            texts.append(sound.text)
        }
        return Self(
            spelling: row.spelling,
            key: row.key,
            isWhole: isWhole,
            first: distances[0],
            nearest: distances.min() ?? distances[0],
            kind: shownFirst.entry.kind,
            support: shownFirst.support,
            popularity: popularity,
            shown: texts,
            sounds: accepted,
            uses: UseOutcome.of(row, against: shown)
        )
    }
}
