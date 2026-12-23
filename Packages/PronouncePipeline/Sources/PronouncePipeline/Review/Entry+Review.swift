import PronounceKit

/// An entry changed by the review (REQ-REV-12).
extension Entry {
    /// The first pronunciation that a card shows as a sound.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - entries: The entries to look in.
    /// - Returns: The pronunciation, or nil when none has it.
    private static func sound(_ ipa: String, of entries: [Entry]) -> Pronunciation? {
        entries.lazy.flatMap(\.pronunciations).first { $0.isSound(ipa) }
    }

    /// Pronunciations with `common` on the first of those labeled `common` or `also`, and `also`
    /// on the others (REQ-MRG-4).
    ///
    /// - Parameter sounds: The pronunciations, in their new order.
    /// - Returns: The pronunciations.
    /// - Throws: `EntryError`, which a valid pronunciation never gives.
    private static func relabeled(_ sounds: [Pronunciation]) throws(EntryError) -> [Pronunciation] {
        // Beside an original-language pronunciation they are `american`.
        let hasOriginal = sounds.contains { !$0.language.isAmericanEnglish }
        var isCommonGiven = false
        var relabeled: [Pronunciation] = []
        for sound in sounds {
            guard [.common, .also, .american].contains(sound.label) else {
                relabeled.append(sound)
                continue
            }
            let label: PronunciationLabel =
                hasOriginal ? .american : (isCommonGiven ? .also : .common)
            isCommonGiven = true
            relabeled.append(try sound.with(label: label, note: sound.note))
        }
        return relabeled
    }

    /// The entry with another description.
    ///
    /// - Parameters:
    ///   - detail: The description.
    ///   - isDetailFromAI: Whether it has the AI's mark (D-406).
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a description that breaks a text rule.
    internal func with(detail: String?, isDetailFromAI: Bool) throws(EntryError) -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: context,
            detail: detail,
            isDetailFromAI: isDetailFromAI,
            sense: sense
        )
    }

    /// The entry with a kind, a series, or a description put right.
    ///
    /// A description the reviewer wrote is marked as the AI's; the series goes with `fiction`, and
    /// a word's sense with `word`; a person keeps no description of the AI's (D-406).
    ///
    /// - Parameter fix: The fix.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func with(_ fix: ReviewFix) throws(EntryError) -> Entry {
        let kind = fix.kind.flatMap(EntryKind.init(code:)) ?? self.kind
        let isFictionNoMore = self.kind == .fiction && kind != .fiction
        let isNewDetail = fix.detail != nil
        let keepsDetail = kind != .person || !isDetailFromAI
        return try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: fix.series ?? (isFictionNoMore ? "" : context),
            detail: fix.detail ?? (keepsDetail ? detail : nil),
            isDetailFromAI: isNewDetail || isDetailFromAI,
            sense: kind == .word ? sense : []
        )
    }

    /// The entry with a sound first, behind only those of the override list (REQ-REV-12).
    ///
    /// A sound the entry lacks comes with the sources it has in another entry of the spelling, but
    /// not with that entry's note or its label, which say whose it is there.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - others: The spelling's entries.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when no entry has the sound, or when it would break a rule.
    internal func leading(with ipa: String, from others: [Entry]) throws(EntryError) -> Entry {
        var sounds = pronunciations
        let chosen: Pronunciation
        if let index = sounds.firstIndex(where: { $0.isSound(ipa) }) {
            chosen = sounds.remove(at: index)
        } else if let other = Self.sound(ipa, of: others) {
            chosen = try other.withoutOwner()
        } else {
            throw .noPronunciations
        }
        sounds.insert(chosen, at: sounds.prefix { $0.sources.contains(.override) }.count)
        return try with(sounds)
    }

    /// The entry without a pronunciation that two reviewers find wrong (REQ-REV-15).
    ///
    /// - Parameter ipa: The pronunciation.
    /// - Returns: The entry.
    /// - Throws: `EntryError.noPronunciations` when it has no other American one.
    internal func without(_ ipa: String) throws(EntryError) -> Entry {
        let left = pronunciations.filter { !$0.isSound(ipa) }
        guard left.contains(where: \.language.isAmericanEnglish) else {
            throw .noPronunciations
        }
        return try with(left)
    }

    /// The entry with another pronunciation in the place of one that two reviewers find wrong
    /// (REQ-REV-15): its own, if it has that one already; else that of another entry of the
    /// spelling, with its sources; else the reviewers' own, which is the AI's.
    ///
    /// - Parameters:
    ///   - ipa: The wrong pronunciation.
    ///   - other: The right one.
    ///   - others: The spelling's entries.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it lacks the wrong one, or would break a rule.
    internal func replacing(_ ipa: String, by other: String, from others: [Entry])
        throws(EntryError) -> Entry
    {
        guard let index = pronunciations.firstIndex(where: { $0.isSound(ipa) }) else {
            throw .noPronunciations
        }
        let isKept = { (sound: Pronunciation) in !sound.isSound(ipa) && !sound.isSound(other) }
        let chosen =
            if let own = Self.sound(other, of: [self]) {
                own
            } else if let known = Self.sound(other, of: others) {
                try known.withoutOwner()
            } else {
                try Pronunciation.reviewers(other)
            }
        return try with(
            pronunciations[..<index].filter(isKept) + [chosen]
                + pronunciations[index...].filter(isKept))
    }

    /// The entry with other pronunciations, labeled anew.
    ///
    /// - Parameter sounds: The pronunciations, in their new order.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule.
    private func with(_ sounds: [Pronunciation]) throws(EntryError) -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: Self.relabeled(sounds),
            context: context,
            detail: detail,
            isDetailFromAI: isDetailFromAI,
            sense: sense
        )
    }
}
