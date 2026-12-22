import PronounceKit

/// What the category step does to pronunciations (REQ-CAT-4, REQ-CAT-5).
extension MergeUnit {
    /// The same without parts of speech, which only a `word` notes (REQ-MRG-6), and with only
    /// the tags that say something else.
    internal var withoutPartsOfSpeech: Self {
        Self(
            source: source,
            profile: profile,
            spelling: spelling,
            detail: detail,
            reference: reference,
            pronunciation: RecordPronunciation(
                ipa: pronunciation.ipa,
                language: pronunciation.language,
                label: pronunciation.label,
                tags: PronunciationNote.withoutPartsOfSpeech(pronunciation.tags),
                reviewed: pronunciation.reviewed
            ),
            identity: identity,
            position: position,
            isBehind: isBehind
        )
    }

    /// The same as a plain entry's pronunciation (REQ-CAT-5).
    ///
    /// - Parameters:
    ///   - keepsDetail: Whether it keeps the article's description, which a `name` does not take:
    ///     its own says what name it is (REQ-ENT-6).
    ///   - isBehind: Whether the article's title is not the spelling itself.
    /// - Returns: The pronunciation.
    internal func ofPlainEntry(keepsDetail: Bool, isBehind: Bool) -> Self {
        Self(
            source: source,
            profile: profile,
            spelling: spelling,
            detail: keepsDetail ? detail : nil,
            reference: reference,
            pronunciation: pronunciation,
            identity: identity,
            position: position,
            isBehind: isBehind
        )
    }

    /// Whether it is the same sound as another (REQ-MRG-2).
    ///
    /// - Parameter sound: The other.
    /// - Returns: True when it is; false for an original-language one.
    internal func isSame(as sound: AmericanIPA) -> Bool {
        identity.americanForm?.isSameSound(as: sound) == true
    }
}

/// An article that becomes a plain entry (REQ-CAT-5).
extension EntryDraft {
    /// Its pronunciations as those of a plain entry: behind the entry's own unless the article's
    /// title is the spelling (D-407), and without a description for a `name`.
    ///
    /// - Parameter kind: The kind it takes, `word` or `name`.
    /// - Returns: The pronunciations.
    internal func plainUnits(as kind: EntryKind) -> [MergeUnit] {
        let isBehind =
            SpellingKeys.mergeKey(entry.context) != SpellingKeys.mergeKey(entry.spelling)
        return units.map { $0.ofPlainEntry(keepsDetail: kind != .name, isBehind: isBehind) }
    }
}
