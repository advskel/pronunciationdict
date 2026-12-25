import PronounceKit

/// What the category step does to pronunciations (REQ-CAT-4, REQ-CAT-5).
extension MergeUnit {
    /// The same without its sound, for a native form (REQ-MRG-13).
    internal var silent: Self {
        with(
            RecordPronunciation(
                ipa: "",
                language: pronunciation.language,
                label: pronunciation.label,
                tags: [],
                reviewed: pronunciation.reviewed,
                written: pronunciation.written
            ))
    }

    /// The same without parts of speech, which only a `word` notes (REQ-MRG-6), and with only
    /// the tags that say something else.
    internal var withoutPartsOfSpeech: Self {
        with(tags: PronunciationNote.withoutPartsOfSpeech(pronunciation.tags))
    }

    /// The same without some tags (REQ-REV-4).
    ///
    /// - Parameter tags: The tags.
    /// - Returns: The pronunciation, with its other tags.
    internal func without(_ tags: [PronunciationTag]) -> Self {
        with(tags: pronunciation.tags.filter { !tags.contains($0) })
    }

    /// The same with other tags.
    ///
    /// - Parameter tags: The tags.
    /// - Returns: The pronunciation.
    private func with(tags: [PronunciationTag]) -> Self {
        with(
            RecordPronunciation(
                ipa: pronunciation.ipa,
                language: pronunciation.language,
                label: pronunciation.label,
                tags: tags,
                reviewed: pronunciation.reviewed,
                written: pronunciation.written
            ))
    }

    /// The same with another native spelling, or none (REQ-MRG-13).
    ///
    /// - Parameter written: The spelling.
    /// - Returns: The pronunciation.
    internal func writing(_ written: NativeSpelling?) -> Self {
        with(
            RecordPronunciation(
                ipa: pronunciation.ipa,
                language: pronunciation.language,
                label: pronunciation.label,
                tags: pronunciation.tags,
                reviewed: pronunciation.reviewed,
                written: written
            ))
    }

    /// The same with another form of its pronunciation, which is the same sound.
    ///
    /// - Parameter pronunciation: The form.
    /// - Returns: The pronunciation.
    private func with(_ pronunciation: RecordPronunciation) -> Self {
        Self(
            source: source,
            profile: profile,
            spelling: spelling,
            detail: detail,
            reference: reference,
            pronunciation: pronunciation,
            identity: identity,
            position: position,
            isBehind: isBehind,
            isAddedName: isAddedName,
            isOfOrigin: isOfOrigin
        )
    }

    /// The same without its record's description: what a meaning takes from an entry that names
    /// something else, or an article that joins a plain entry gives it (REQ-CAT-4, REQ-CAT-5,
    /// D-415).
    ///
    /// - Parameter isBehind: Whether it comes from an article that joins a plain entry, whose own
    ///   sounds it then follows.
    /// - Returns: The pronunciation.
    internal func withoutDetail(isBehind: Bool) -> Self {
        Self(
            source: source,
            profile: profile,
            spelling: spelling,
            detail: nil,
            reference: reference,
            pronunciation: pronunciation,
            identity: identity,
            position: position,
            isBehind: isBehind,
            isAddedName: isAddedName,
            isOfOrigin: isOfOrigin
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

/// An article among a spelling's entries (REQ-CAT-5).
extension EntryDraft {
    /// Whether it is titled with the spelling itself: *Leading*, but neither *Spanish real* nor
    /// *Nice (biscuit)*.
    internal var isTitledWithSpelling: Bool {
        !entry.context.isEmpty
            && SpellingKeys.mergeKey(entry.context) == SpellingKeys.mergeKey(entry.spelling)
    }

    /// Whether its title is the spelling but for a part in parentheses, such as *Nice (biscuit)*.
    internal var isNamedAsSpelling: Bool {
        SpellingKeys.mergeKey(WikipediaKind.withoutParentheses(entry.context))
            == SpellingKeys.mergeKey(entry.spelling)
    }

    /// Whether two or more source families, other than the guides and the AI answers, agree on
    /// the way it is first said (D-415).
    internal var isFirstSoundAgreed: Bool {
        guard let first = sounds.first else {
            return false
        }
        let agreeing = units.filter { unit in
            !PipelineConstants.guides.contains(unit.source)
                && unit.source != PipelineConstants.generated && unit.isSame(as: first)
        }
        return Set(agreeing.map(\.profile.family)).count >= PipelineConstants.agreeingFamilies
    }

    /// Whether another entry is said nearly as this one is first said (D-415).
    ///
    /// - Parameter other: The other entry.
    /// - Returns: True when one of its sounds is.
    internal func isSaidNearly(as other: Self) -> Bool {
        guard let first = sounds.first else {
            return false
        }
        return other.sounds.contains { $0.isNearlySame(as: first) }
    }
}
