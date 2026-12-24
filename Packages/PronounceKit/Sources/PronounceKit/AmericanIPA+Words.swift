/// One word of a pronunciation of several, as it is said alone (REQ-MRG-12, D-401).
extension AmericanIPA {
    /// The tokens that syllables were made of, each mark before its syllable.
    ///
    /// - Parameter syllables: The syllables of one word.
    /// - Returns: The tokens.
    internal static func tokens(of syllables: [Syllable]) -> [IPAToken] {
        syllables.flatMap { syllable in
            (syllable.stress == .unstressed ? [] : [IPAToken.stress(syllable.stress)])
                + syllable.phonemes.map(IPAToken.phoneme)
        }
    }

    /// The pronunciation of one of this pronunciation's words, with the marks a word alone
    /// takes: a lone syllable has none (REQ-IPA-5), and a word with a secondary stress and no
    /// primary takes the primary where its first secondary stands, as D-299 has it for the
    /// small model.
    ///
    /// *Daario Naharis* ˈdɑɹioʊ nəˈhɑɹɪs gives ˈdɑɹioʊ, and *Stellantis North America*
    /// stɛˌlæntɪs ˌnɔɹθ əˈmɛɹɪkə gives stɛˈlæntɪs.
    ///
    /// - Parameters:
    ///   - index: The word's place, from 0.
    ///   - form: The form this pronunciation was made in.
    /// - Returns: The word's pronunciation, or nil when there is no such word, or when it has
    ///   more than one syllable and no stress mark, as an unstressed word of a phrase may.
    public func word(at index: Int, form: IPAForm = .generalAmerican) -> AmericanIPA? {
        guard words.indices.contains(index) else {
            return nil
        }
        var syllables = words[index]
        if !syllables.contains(where: { $0.stress == .primary }),
            let first = syllables.firstIndex(where: { $0.stress == .secondary })
        {
            syllables[first].stress = .primary
        }
        return try? AmericanIPA(tokens: [Self.tokens(of: syllables)], form: form)
    }
}
