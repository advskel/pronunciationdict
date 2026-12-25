/// The checks a pronunciation passes in an entry and in a record (REQ-ENT-4, REQ-ENT-7).
internal enum PronunciationCheck {
    /// Checks that a pronunciation is already in its stored form (REQ-ENT-4).
    ///
    /// A native form may have no sound (REQ-ENT-10).
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - language: Its language.
    ///   - keepsVowelsBeforeR: Whether it keeps the vowel its source gives before ɹ
    ///     (REQ-IPA-10).
    /// - Returns: The American English pronunciation, or nil for another language.
    /// - Throws: `EntryError` when it cannot be read or is not in its stored form.
    internal static func ipa(_ ipa: String, language: LanguageTag, keepsVowelsBeforeR: Bool)
        throws(EntryError) -> AmericanIPA?
    {
        guard language.isAmericanEnglish else {
            guard !ipa.isEmpty else {
                return nil
            }
            let original: OriginalIPA
            do {
                original = try OriginalIPA(ipa)
            } catch {
                throw .invalidOriginalIPA(error)
            }
            // Scalar by scalar: Swift's `==` would call a decomposed string equal to its NFC form.
            guard original.text.unicodeScalars.elementsEqual(ipa.unicodeScalars) else {
                throw .notStoredForm(original.text)
            }
            return nil
        }
        let american: AmericanIPA
        do {
            american = try AmericanIPA(
                ipa, form: keepsVowelsBeforeR ? .keepingVowelsBeforeR : .generalAmerican)
        } catch {
            throw .invalidAmericanIPA(error)
        }
        guard american.text == ipa else {
            throw .notStoredForm(american.text)
        }
        return american
    }

    /// Checks that a language other than `en-US` may be an original language: not English,
    /// `und`, `mul`, or `zxx` (REQ-REC-3, D-151).
    ///
    /// - Parameter language: The pronunciation's language.
    /// - Throws: `EntryError.notOriginalLanguage` for such a language.
    internal static func language(_ language: LanguageTag) throws(EntryError) {
        if !language.isAmericanEnglish, !language.isOriginalLanguage {
            throw .notOriginalLanguage(language.code)
        }
    }

    /// Checks that a label fits its language: `original` exactly for another language
    /// (REQ-ENT-7).
    ///
    /// - Parameters:
    ///   - label: The label, or nil when a record leaves it to the merge.
    ///   - language: The pronunciation's language.
    /// - Throws: `EntryError.labelContradictsLanguage` when they disagree.
    internal static func label(_ label: PronunciationLabel?, language: LanguageTag)
        throws(EntryError)
    {
        let contradicts =
            language.isAmericanEnglish ? label == .original : label.map { $0 != .original } ?? false
        if contradicts {
            throw .labelContradictsLanguage
        }
    }

    /// Checks a pronunciation's references: each names one of its sources, passes the text rules
    /// of REQ-REC-3, and is given once (REQ-DB-10, D-92, R1-20).
    ///
    /// - Parameters:
    ///   - references: The references.
    ///   - sources: The pronunciation's sources.
    /// - Throws: `EntryError.invalidReference` for the first reference that breaks a rule.
    internal static func references(_ references: [SourceReference], sources: [SourceCode])
        throws(EntryError)
    {
        var seen: Set<SourceReference> = []
        for reference in references {
            do {
                try Entry.checkText(reference.text, field: "reference")
            } catch {
                throw .invalidReference(reference)
            }
            guard sources.contains(reference.source), seen.insert(reference).inserted else {
                throw .invalidReference(reference)
            }
        }
    }
}
