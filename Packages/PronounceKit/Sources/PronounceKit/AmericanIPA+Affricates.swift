/// Joining the affricates a source writes as two symbols (D-190).
extension AmericanIPA {
    /// The tokens of each word: each stressed syllable's mark, then its phonemes.
    private var wordTokens: [[IPAToken]] {
        words.map { syllables in
            syllables.flatMap { syllable in
                let mark: [IPAToken] =
                    syllable.stress == .unstressed ? [] : [.stress(syllable.stress)]
                return mark + syllable.phonemes.map(IPAToken.phoneme)
            }
        }
    }

    /// The pronunciation with t and ʃ joined into tʃ, and d and ʒ into dʒ, unless the spelling
    /// keeps them apart (D-190).
    ///
    /// A source that writes the affricate as two symbols, as Wikipedia's template can (`t` `ʃ`
    /// for *bitch*), means the one sound, except where the spelling has t before sh
    /// (*courtship*, *nutshell*) or d before zh, s, or g. Only two phonemes side by side in one
    /// word, with no stress mark between them, are joined: those the stored form writes with a
    /// dot (REQ-IPA-4). Call it once the spelling the pronunciation is for is known.
    ///
    /// - Parameters:
    ///   - spelling: The spelling the pronunciation is for.
    ///   - form: The form the pronunciation was made in (A-4, REQ-IPA-10).
    /// - Returns: The pronunciation, normalized again (REQ-IPA-8); itself when nothing is joined.
    /// - Throws: `IPAError` when the joined phonemes cannot be normalized.
    public func joiningAffricates(spelling: String, form: IPAForm = .generalAmerican)
        throws(IPAError) -> AmericanIPA
    {
        let tokens = wordTokens
        let joined = Affricates.joined(tokens, spelling: spelling)
        guard joined != tokens else {
            return self
        }
        return try AmericanIPA(tokens: joined, form: form)
    }
}
