import PronounceKit

/// A pronunciation moved or made by the review (REQ-REV-12, REQ-REV-15).
extension Pronunciation {
    /// Whether source families enough give it to settle it, the AI answers left out (REQ-REV-11).
    internal var isSettled: Bool {
        SoundMeasure.families(of: self) >= PipelineConstants.settlingFamilies
    }

    /// A reviewer's own pronunciation, with the AI's source, label, and confidence (REQ-GEN-7).
    ///
    /// - Parameter ipa: The American IPA.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal static func reviewers(_ ipa: String) throws(EntryError) -> Self {
        let source = PipelineConstants.generated
        return try Self(
            ipa: ipa,
            language: .americanEnglish,
            label: .aiAnswer,
            sources: [source],
            confidence: PipelineConstants.sourceProfiles[source]?.confidence ?? 0,
            reviewed: false
        )
    }

    /// Whether a card shows this pronunciation as a sound that a review names.
    ///
    /// - Parameter ipa: The sound's American IPA.
    /// - Returns: True when it does; false for a pronunciation in another language.
    internal func isSound(_ ipa: String) -> Bool {
        guard let own = americanIPA else {
            return false
        }
        return own.text == ipa
            || (try? AmericanIPA(ipa, form: .keepingVowelsBeforeR))?.isCardSound(as: own) == true
    }

    /// The pronunciation with another label and note.
    ///
    /// - Parameters:
    ///   - label: The label.
    ///   - note: The note, if any.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func with(label: PronunciationLabel, note: String?) throws(EntryError) -> Self {
        try Self(
            ipa: ipa,
            language: language,
            label: label,
            sources: sources,
            confidence: confidence,
            note: note,
            reviewed: reviewed,
            references: references
        )
    }

    /// The pronunciation as another entry of the spelling takes it: with its sources, but without
    /// the note and the label `local` or `self`, which say whose it is where it stands.
    ///
    /// - Returns: The pronunciation, in General American form unless the override list gives it
    ///   (REQ-IPA-10).
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func withoutOwner() throws(EntryError) -> Self {
        guard label.keepsVowelsBeforeR else {
            return try with(label: label, note: nil)
        }
        let general =
            sources.contains(.override) ? ipa : (try? AmericanIPA(ipa))?.text ?? ipa
        return try Self(
            ipa: general,
            language: language,
            label: .also,
            sources: sources,
            confidence: confidence,
            reviewed: reviewed,
            references: references
        )
    }
}

/// A sound as the cards tell sounds apart.
extension AmericanIPA {
    /// Whether a card shows this pronunciation and another as one sound (REQ-UI-9).
    ///
    /// - Parameter other: The other.
    /// - Returns: True when it does.
    internal func isCardSound(as other: Self) -> Bool {
        let keys = SameSoundKey.cardKeys(of: [self, other])
        return keys[self] == keys[other]
    }
}
