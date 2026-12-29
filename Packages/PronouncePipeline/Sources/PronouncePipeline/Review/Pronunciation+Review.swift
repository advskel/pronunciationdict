import PronounceKit

/// A pronunciation moved or made by the review (REQ-REV-12, REQ-REV-15).
extension Pronunciation {
    /// Whether source families enough give it to settle it, the AI answers left out (REQ-REV-11).
    internal var isSettled: Bool {
        SoundMeasure.families(of: self) >= PipelineConstants.settlingFamilies
    }

    /// Whether no source but CMUdict and what was made from it gives the pronunciation, whose
    /// names are as often wrong as right (REQ-REV-7, REQ-REV-15, D-456).
    internal var isGuessed: Bool {
        sources.allSatisfy { source in
            PipelineConstants.sourceProfiles[source]?.family == PipelineConstants.guessingFamily
        }
    }

    /// Whether only the AI answers give the pronunciation.
    internal var isAnswer: Bool { sources == [PipelineConstants.generated] }

    /// Whether only Moby gives the pronunciation, whose phrases say some words as nobody does
    /// (REQ-REV-15, D-466).
    internal var isMobysAlone: Bool { sources == [PipelineConstants.moby] }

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

    /// Whether this pronunciation is a sound that an answer names.
    ///
    /// - Parameter ipa: The sound's American IPA.
    /// - Returns: True when it is; false for a pronunciation in another language.
    internal func isSound(_ ipa: String) -> Bool {
        guard let own = americanIPA else {
            return false
        }
        return own.text == ipa
            || (try? AmericanIPA(ipa, form: .keepingVowelsBeforeR))?.isListed(as: own) == true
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
            references: references,
            written: written
        )
    }

    /// The pronunciation with what another one of the same sound has: its sources and their
    /// references, and the confidence of both (REQ-MRG-2, REQ-MRG-5).
    ///
    /// - Parameter other: The other.
    /// - Returns: The pronunciation, with its own text and note.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func joined(with other: Self) throws(EntryError) -> Self {
        let rank = { (source: SourceCode) in
            PipelineConstants.sourceProfiles[source]?.rank ?? .max
        }
        let every = Set(sources + other.sources).sorted { rank($0) < rank($1) }
        let families = Set(every.map { PipelineConstants.families[$0] ?? $0.rawValue })
        let isAgreed = families.count >= PipelineConstants.agreeingFamilies
        // P-ENT-2: only what no source but the AI gives is its answer.
        let isAnswerNoMore = label == .aiAnswer && other.label != .aiAnswer
        return try Self(
            ipa: ipa,
            language: language,
            label: isAnswerNoMore ? .also : label,
            sources: every,
            confidence: max(
                confidence, other.confidence, isAgreed ? PipelineConstants.agreementConfidence : 0),
            note: note,
            reviewed: reviewed || other.reviewed,
            references: Array(Set(references + other.references)),
            written: written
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

/// A sound as the review tells sounds apart.
extension AmericanIPA {
    /// Whether a line of the review lists this pronunciation and another as one sound (REQ-REV-2).
    ///
    /// - Parameter other: The other.
    /// - Returns: True when it does.
    internal func isListed(as other: Self) -> Bool {
        let keys = SameSoundKey.cardKeys(of: [self, other])
        return keys[self] == keys[other]
    }

    /// Whether this pronunciation has the same sounds as another, wherever either is stressed: a
    /// phrase is as often stressed on its first word as on its last (D-466).
    ///
    /// - Parameter other: The other.
    /// - Returns: True when it has.
    internal func hasSounds(of other: Self) -> Bool {
        let sounds = [self, other].map { ipa in
            ipa.phonemesByWord.joined().map { PipelineConstants.unstressed[$0] ?? $0 }
        }
        return sounds[0] == sounds[1]
    }
}
