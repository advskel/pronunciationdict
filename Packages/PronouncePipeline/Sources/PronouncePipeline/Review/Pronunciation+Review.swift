import PronounceKit

/// A pronunciation moved by the review (REQ-REV-12).
extension Pronunciation {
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
