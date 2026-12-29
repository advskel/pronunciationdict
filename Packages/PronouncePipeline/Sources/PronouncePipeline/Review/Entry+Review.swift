import PronounceKit

/// An entry changed by the review (REQ-REV-12).
extension Entry {
    /// The context, or nothing where it only repeats the spelling, as an article's title does.
    internal var tellingContext: String {
        SpellingKeys.mergeKey(context) == SpellingKeys.mergeKey(spelling) ? "" : context
    }

    /// Whether only the description says which thing of its kind the entry is, so that a spelling
    /// can have two such entries with different ones (REQ-ENT-2, D-458).
    ///
    /// A name's description says only what sort of name it is.
    internal var isToldByDetail: Bool { kind != .name && tellingContext.isEmpty }

    /// The first American English pronunciation, the one a card leads with.
    internal var firstSound: Pronunciation? {
        pronunciations.first(where: \.language.isAmericanEnglish)
    }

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
    internal static func relabeled(_ sounds: [Pronunciation]) throws(EntryError) -> [Pronunciation]
    {
        // Beside an original-language pronunciation they are `american`.
        let hasOriginal = sounds.contains { !$0.language.isAmericanEnglish && !$0.ipa.isEmpty }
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

    /// Pronunciations as an entry holds them: the American ones first (REQ-MRG-7), without the
    /// parts of speech where these tell them apart no more (REQ-MRG-6), labeled anew.
    ///
    /// - Parameter sounds: The pronunciations, in their new order.
    /// - Returns: The pronunciations.
    /// - Throws: `EntryError` when one would break a rule.
    private static func settled(_ sounds: [Pronunciation]) throws(EntryError) -> [Pronunciation] {
        let american = sounds.filter(\.language.isAmericanEnglish)
        let notes = PronunciationNote.settled(american.map(\.note))
        var ordered: [Pronunciation] = []
        for (sound, note) in zip(american, notes) {
            ordered.append(try sound.with(label: sound.label, note: note))
        }
        return try relabeled(ordered + sounds.filter { !$0.language.isAmericanEnglish })
    }

    /// Whether the entry says nothing but its kind and is said nearly as a meaning that a reviewer
    /// adds, so that it is that meaning (REQ-REV-12, D-458).
    ///
    /// - Parameters:
    ///   - addition: The meaning.
    ///   - spelling: How it is written.
    /// - Returns: False where the sounds are far apart: *cinque*, SINK, is not the Italian five.
    internal func isBare(as addition: ReviewAddition, spelled spelling: String) -> Bool {
        guard detail == nil, sense.isEmpty, tellingContext == (addition.series ?? ""),
            SpellingKeys.sameIgnoringCase(self.spelling, spelling),
            let sound = try? AmericanIPA(addition.ipa)
        else {
            return false
        }
        let own = pronunciations.compactMap(\.americanIPA)
        return PronunciationScore(answer: sound, accepted: own).distance != .far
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
    /// A description the reviewer wrote is marked as the AI's; the series goes with `fiction`, a
    /// word's sense with `word`, and "surname" with `name`; a person keeps no description of the
    /// AI's (D-406). An article's title goes when it is not the title of what the new description
    /// tells of (D-455), and a native language without a spelling or a sound goes with `name`
    /// (REQ-ENT-10).
    ///
    /// - Parameters:
    ///   - fix: The fix.
    ///   - spelling: How the entry is written with it (`MeaningCapitals`).
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func with(_ fix: ReviewFix, spelled spelling: String) throws(EntryError) -> Entry {
        let kind = fix.kind.flatMap(EntryKind.init(code:)) ?? self.kind
        let isNameNoMore = self.kind == .name && kind != .name
        let isFictionNoMore = self.kind == .fiction && kind != .fiction
        let keepsDetail = !isNameNoMore && (kind != .person || !isDetailFromAI)
        let isOther =
            kind != .fiction
            && fix.detail.map { detail in
                !ArticleTitle.isOf(context, spelling: spelling, told: detail)
            } == true
        return try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations.filter { kind == .name || !$0.isLanguageAlone },
            context: fix.series ?? (isFictionNoMore || isOther ? "" : context),
            detail: fix.detail ?? (keepsDetail ? detail : nil),
            isDetailFromAI: fix.detail != nil || isDetailFromAI,
            sense: kind == .word ? sense : []
        )
    }

    /// The entry with the pronunciations of another one of the same thing after its own, one that
    /// both have with the sources of both (REQ-REV-12, D-458).
    ///
    /// - Parameters:
    ///   - other: The other entry.
    ///   - known: The one of the two that had the kind already, whose context and description stay
    ///     if it has any.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule.
    internal func joined(with other: Entry, known: Entry) throws(EntryError) -> Entry {
        let told = [known, self, other].first { $0.detail != nil } ?? known
        var sounds = pronunciations
        for sound in other.pronunciations {
            let index = sounds.firstIndex { own in
                own.language == sound.language && own.written == sound.written
                    && (own.ipa == sound.ipa
                        || (sound.americanIPA.map { own.isSound($0.text) } == true))
            }
            if let index {
                sounds[index] = try sounds[index].joined(with: sound)
            } else {
                sounds.append(sound)
            }
        }
        return try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: Self.settled(sounds),
            context: [known, self, other].map(\.context).first { !$0.isEmpty } ?? "",
            detail: told.detail,
            isDetailFromAI: told.isDetailFromAI,
            sense: sense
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
        guard let sound = Self.sound(ipa, of: [self] + others) else {
            throw .noPronunciations
        }
        return try leading(with: ipa, orElse: try sound.withoutOwner())
    }

    /// The entry with a sound first, behind only those of the override list: its own, or another
    /// where it lacks it.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - other: The pronunciation to take where the entry lacks the sound.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule.
    internal func leading(with ipa: String, orElse other: Pronunciation) throws(EntryError)
        -> Entry
    {
        var sounds = pronunciations
        let own = sounds.firstIndex { $0.isSound(ipa) }.map { sounds.remove(at: $0) }
        sounds.insert(own ?? other, at: sounds.prefix { $0.sources.contains(.override) }.count)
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

    /// The entry without a pronunciation that another entry of the spelling lost, or with that
    /// entry's right one in its place where it has no other (REQ-REV-15).
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - right: The right one, if any is known.
    ///   - other: The entry that lost it and has the right one.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it lacks the wrong one, or would break a rule.
    internal func without(_ ipa: String, orElse right: String?, of other: Entry)
        throws(EntryError) -> Entry
    {
        guard pronunciations.contains(where: { $0.isSound(ipa) }) else {
            throw .noPronunciations
        }
        if let left = try? without(ipa) {
            return left
        }
        guard let right else {
            throw .noPronunciations
        }
        return try replacing(ipa, by: right, from: [other])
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
        let chosen = try given(other, from: others)
        return try with(
            pronunciations[..<index].filter(isKept) + [chosen]
                + pronunciations[index...].filter(isKept))
    }

    /// The entry with a reviewer's sound beside its own (REQ-REV-15, D-509, D-514).
    ///
    /// - Parameters:
    ///   - pair: The two sounds.
    ///   - others: The spelling's entries.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it lacks its own, or would break a rule.
    internal func with(_ pair: SoundPair, from others: [Entry]) throws(EntryError) -> Entry {
        let theirs = try given(pair.theirs, from: others)
        var sounds = pronunciations.filter { !$0.isSound(pair.theirs) }
        guard let place = sounds.firstIndex(where: { $0.isSound(pair.ours) }) else {
            throw .noPronunciations
        }
        sounds.insert(theirs, at: pair.isTheirsFirst ? place : place + 1)
        return try with(sounds)
    }

    /// A sound that reviewers give the entry: its own, if it has that one already; else that of
    /// another entry of the spelling, with its sources; else the reviewers' own, which is the AI's.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - others: The spelling's entries.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it would break a rule.
    private func given(_ ipa: String, from others: [Entry]) throws(EntryError) -> Pronunciation {
        if let own = Self.sound(ipa, of: [self]) {
            return own
        }
        if let known = Self.sound(ipa, of: others) {
            return try known.withoutOwner()
        }
        return try Pronunciation.reviewers(ipa)
    }

    /// The entry with other pronunciations.
    ///
    /// - Parameter sounds: The pronunciations, in their new order.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule.
    private func with(_ sounds: [Pronunciation]) throws(EntryError) -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: Self.settled(sounds),
            context: context,
            detail: detail,
            isDetailFromAI: isDetailFromAI,
            sense: sense
        )
    }
}
