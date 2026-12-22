import PronounceKit

/// One pronunciation of a card before it is shown: the same sound as each of the card's entries
/// gives it, or the same original-language pronunciation (REQ-UI-11, D-396).
internal struct SoundForms {
    /// The pronunciations, in the order of their entries, at least one.
    internal let forms: [Pronunciation]

    /// The label the card shows (REQ-UI-11).
    internal let label: PronunciationLabel

    /// The sounds of a card's entries: its own first, then the others in the order of the entries,
    /// then the original-language pronunciations (REQ-UI-11).
    ///
    /// Which forms are the same is decided over the card's own forms, so that a favorite's copy,
    /// which holds no others, makes the same card again (REQ-USR-2).
    ///
    /// - Parameter entries: The card's entries, each with only the pronunciations it shows; the
    ///   first one's first American English pronunciation is the card's own sound.
    /// - Returns: The sounds.
    internal static func sounds(of entries: [Entry]) -> [Self] {
        let all = entries.flatMap(\.pronunciations)
        let keys = SameSoundKey.cardKeys(of: all.compactMap(\.americanIPA))
        let american = grouped(all.filter(\.language.isAmericanEnglish)) { pronunciation in
            pronunciation.americanIPA.flatMap { keys[$0] }
        }
        let originals = grouped(all.filter { !$0.language.isAmericanEnglish }) { pronunciation in
            [pronunciation.language.code, pronunciation.ipa]
        }
        let labeled = american.indices.map { index in
            // REQ-UI-11: what a label becomes when the entries do not agree on it.
            let common: PronunciationLabel = index == 0 ? .common : .also
            return Self(
                forms: american[index],
                label: label(of: american[index], unsettled: originals.isEmpty ? common : .american)
            )
        }
        return labeled + originals.map { Self(forms: $0, label: .original) }
    }

    /// The label of a sound: the one its entries give it when they agree, an AI answer's or a
    /// guess's counting only when no other entry has the sound (REQ-UI-11).
    ///
    /// - Parameters:
    ///   - forms: The sound's forms.
    ///   - unsettled: The label when the entries do not agree.
    /// - Returns: The label.
    private static func label(of forms: [Pronunciation], unsettled: PronunciationLabel)
        -> PronunciationLabel
    {
        let labels = Set(forms.map(\.label))
        let sourced = labels.subtracting([.aiAnswer, .guess])
        let counted = sourced.isEmpty ? labels : sourced
        return counted.count == 1 ? counted.first ?? unsettled : unsettled
    }

    /// Pronunciations grouped by a key, each group where its first one stands.
    ///
    /// - Parameters:
    ///   - pronunciations: The pronunciations.
    ///   - key: The key of one.
    /// - Returns: The groups.
    private static func grouped<Key: Hashable>(
        _ pronunciations: [Pronunciation], by key: (Pronunciation) -> Key
    ) -> [[Pronunciation]] {
        var places: [Key: Int] = [:]
        var groups: [[Pronunciation]] = []
        for pronunciation in pronunciations {
            let own = key(pronunciation)
            if let place = places[own] {
                groups[place].append(pronunciation)
            } else {
                places[own] = groups.count
                groups.append([pronunciation])
            }
        }
        return groups
    }

    /// The label `local` or `self` that an entry gives one of a card's sounds and the card does
    /// not show, which the entry's meaning says instead (REQ-UI-11).
    ///
    /// - Parameters:
    ///   - entry: The entry, with only the pronunciations the card shows.
    ///   - sounds: The card's sounds.
    /// - Returns: The label, or nil when none was lost.
    internal static func labelLost(by entry: Entry, in sounds: [Self]) -> PronunciationLabel? {
        entry.pronunciations.first { pronunciation in
            (pronunciation.label == .local || pronunciation.label == .own)
                && sounds.contains { sound in
                    sound.label != pronunciation.label && sound.forms.contains(pronunciation)
                }
        }?
        .label
    }
}
