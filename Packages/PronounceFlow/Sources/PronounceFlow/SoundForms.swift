import PronounceKit

/// One pronunciation of a card before it is shown: the same sound as each of the card's entries
/// gives it, two that read the same being one, or the same original-language pronunciation
/// (REQ-UI-11, D-396, D-464); for another language, every native form in it (D-472).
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
        let keys = SameSoundKey.readingKeys(of: all.compactMap(\.americanIPA))
        let american = grouped(all.filter(\.language.isAmericanEnglish)) { pronunciation in
            pronunciation.americanIPA.flatMap { keys[$0] }
        }
        let originals = grouped(all.filter { !$0.language.isAmericanEnglish }) { pronunciation in
            pronunciation.language.code
        }
        // REQ-UI-34: the ways to say a word that its entry calls common, when they are several.
        let called = entries.first?.pronunciations.filter(\.label.isMain) ?? []
        let main = called.count > 1 ? called : []
        let labeled = american.enumerated().map { index, forms in
            if let own = main.first(where: forms.contains) {
                return Self(forms: forms, label: own.label)
            }
            // REQ-UI-11: what a label becomes when the entries do not agree on it.
            let common: PronunciationLabel = index == 0 ? .common : .also
            let unsettled = originals.isEmpty ? common : .american
            return Self(
                forms: forms,
                label: index == 0
                    ? agreedLabel(of: forms) ?? unsettled
                    : otherLabel(of: forms, unsettled: unsettled)
            )
        }
        return labeled + originals.map { Self(forms: $0, label: .original) }
    }

    /// The label a sound's entries give it when they agree, an AI answer's or a guess's counting
    /// only when no other entry has the sound (REQ-UI-11).
    ///
    /// - Parameter forms: The sound's forms.
    /// - Returns: The label, or nil when the entries do not agree.
    private static func agreedLabel(of forms: [Pronunciation]) -> PronunciationLabel? {
        let labels = Set(forms.map(\.label))
        let sourced = labels.subtracting([.aiAnswer, .guess])
        let counted = sourced.isEmpty ? labels : sourced
        return counted.count == 1 ? counted.first : nil
    }

    /// The label of a sound that is not the card's own: the `local` or `self` that an entry gives
    /// it, the first entry's when they differ, else the one its entries agree on, but never
    /// `common`, which only a card's main sounds are (REQ-UI-11, REQ-UI-34, D-422).
    ///
    /// - Parameters:
    ///   - forms: The sound's forms.
    ///   - unsettled: The label in place of `common`, and when the entries do not agree.
    /// - Returns: The label.
    private static func otherLabel(of forms: [Pronunciation], unsettled: PronunciationLabel)
        -> PronunciationLabel
    {
        if let kept = forms.first(where: { isLocalOrOwn($0.label) }) {
            return kept.label
        }
        let agreed = agreedLabel(of: forms) ?? unsettled
        return agreed == .common ? unsettled : agreed
    }

    /// Whether a label says whose pronunciation a sound is: a place's people's, or the person's
    /// own.
    ///
    /// - Parameter label: The label.
    /// - Returns: True for `local` and `self`.
    private static func isLocalOrOwn(_ label: PronunciationLabel) -> Bool {
        label == .local || label == .own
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

    /// The label `local` or `self` that an entry gives the card's own sound and the card does not
    /// show, which the entry's meaning says instead (REQ-UI-11).
    ///
    /// Any other sound keeps such a label, so the meaning says nothing of it: "(local)" after
    /// Chicago would be read as the sound above it (D-422).
    ///
    /// - Parameters:
    ///   - entry: The entry, with only the pronunciations the card shows.
    ///   - sounds: The card's sounds.
    /// - Returns: The label, or nil when none was lost.
    internal static func labelLost(by entry: Entry, in sounds: [Self]) -> PronunciationLabel? {
        guard let own = sounds.first else {
            return nil
        }
        return entry.pronunciations.first { pronunciation in
            isLocalOrOwn(pronunciation.label) && pronunciation.label != own.label
                && own.forms.contains(pronunciation)
        }?
        .label
    }

    /// Whether the sound's label is a `local` or `self` that an entry gives it, so that its note
    /// names the entry's meaning when it is not the card's own sound (REQ-UI-11, D-422).
    ///
    /// - Parameter entry: The entry, with only the pronunciations the card shows.
    /// - Returns: True when the entry labels the sound so.
    internal func isLocalOrOwn(by entry: Entry) -> Bool {
        Self.isLocalOrOwn(label)
            && entry.pronunciations.contains { $0.label == label && forms.contains($0) }
    }
}
