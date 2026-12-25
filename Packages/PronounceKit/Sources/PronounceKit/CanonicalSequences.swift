/// Table 2.1 of `03`: the sequences that are always written in one canonical form (REQ-IPA-7).
internal enum CanonicalSequences {
    /// The vowels that the rows merging sounds before ɹ rewrite (A-4), with what each becomes.
    ///
    /// They do not apply in the form of REQ-IPA-10 (D-75). ʌɹ also merges, into ɝ.
    private static let mergedBeforeR: [String: String] = [
        "i": "ɪ", "eɪ": "ɛ", "æ": "ɛ", "u": "ʊ", "oʊ": "ɔ",
    ]

    /// The diphthongs that take ɚ for ɹ when the ɹ is not followed by a vowel, and that take the
    /// stress before it in a word without a mark (D-152).
    internal static let diphthongsBeforeR: Set<String> = ["aɪ", "aʊ", "ɔɪ"]

    /// The phoneme that merges with ɹ into ɝ (A-4).
    private static let strutVowel = "ʌ"

    /// The r-colored vowels, which hold their ɹ already: an ɹ after one, with no vowel after it,
    /// is not written again (D-135).
    private static let rColoredVowels: Set<String> = [
        IPASymbols.rColoredVowel, IPASymbols.rColoredSchwa,
    ]

    /// Writes the sequences of table 2.1 of one word in their canonical form.
    ///
    /// A stress mark blocks a row where it stands after normalizing: a row is blocked exactly
    /// when its ɹ directly precedes a stressed vowel (REQ-IPA-7, D-76).
    ///
    /// - Parameters:
    ///   - word: The word's phonemes, each vowel with its stress.
    ///   - form: Whether the rows that merge sounds apply (A-4, REQ-IPA-10).
    /// - Returns: The word's phonemes in canonical form.
    internal static func apply(to word: [IPASegment], form: IPAForm) -> [IPASegment] {
        let merges = form == .generalAmerican
        var result: [IPASegment] = []
        var index = 0
        while index < word.count {
            let segment = word[index]
            let next = word.dropFirst(index + 1).first
            let rhoticFollows = next?.symbol == IPASymbols.rhotic
            let unblocked = rhoticFollows && !isBlocked(word, rhoticAt: index + 1)
            let vowelAfterRhotic =
                rhoticFollows && word.dropFirst(index + 1).dropFirst().first?.isVowel == true
            let symbol = segment.symbol
            if symbol == IPASymbols.rewrittenVowel {
                // ɜɹ and ɜ are ɝ.
                result.append(IPASegment(symbol: IPASymbols.rColoredVowel, stress: segment.stress))
                index += unblocked ? IPASymbols.vowelAndRhotic : 1
            } else if merges, symbol == strutVowel, unblocked {
                // ʌɹ is ɝ (A-4).
                result.append(IPASegment(symbol: IPASymbols.rColoredVowel, stress: segment.stress))
                index += IPASymbols.vowelAndRhotic
            } else if symbol == IPASymbols.schwa, unblocked, !vowelAfterRhotic {
                // əɹ is ɚ when the ɹ is not followed by a vowel.
                result.append(IPASegment(symbol: IPASymbols.rColoredSchwa, stress: segment.stress))
                index += IPASymbols.vowelAndRhotic
            } else if symbol == IPASymbols.rColoredSchwa, next?.isVowel == true {
                // ɚ is əɹ when a vowel follows. One symbol, so no mark can block it.
                result.append(IPASegment(symbol: IPASymbols.schwa, stress: segment.stress))
                result.append(IPASegment(symbol: IPASymbols.rhotic))
                index += 1
            } else if merges, unblocked, let merged = mergedBeforeR[symbol] {
                // iɹ, eɪɹ, æɹ, uɹ, and oʊɹ take the short vowel (A-4).
                result.append(IPASegment(symbol: merged, stress: segment.stress))
                index += 1
            } else if diphthongsBeforeR.contains(symbol), unblocked, !vowelAfterRhotic {
                // aɪɹ, aʊɹ, and ɔɪɹ are aɪɚ, aʊɚ, and ɔɪɚ when the ɹ is not followed by a vowel.
                result.append(segment)
                result.append(IPASegment(symbol: IPASymbols.rColoredSchwa))
                index += IPASymbols.vowelAndRhotic
            } else {
                result.append(segment)
                index += 1
            }
        }
        return withoutRhoticAfterRColored(result)
    }

    /// Drops an ɹ that follows ɝ or ɚ and has no vowel after it (D-135).
    ///
    /// ɝɹ and ɚɹ are ɝ and ɚ there; before a vowel the ɹ stays, as in *bitterroot*. It runs after
    /// the other rows, so that an ɝ or ɚ they wrote is treated the same way.
    ///
    /// - Parameter word: The word's phonemes after the other rows.
    /// - Returns: The phonemes without those ɹ.
    private static func withoutRhoticAfterRColored(_ word: [IPASegment]) -> [IPASegment] {
        var result: [IPASegment] = []
        for (index, segment) in word.enumerated() {
            let vowelFollows = word.dropFirst(index + 1).first?.isVowel == true
            if segment.symbol == IPASymbols.rhotic, !vowelFollows, let last = result.last,
                rColoredVowels.contains(last.symbol),
                !LegalOnsets.opensAtMark(word, rhoticAt: index)
            {
                continue
            }
            result.append(segment)
        }
        return result
    }

    /// Whether a stress mark stands before an ɹ once marks stand at syllable starts: exactly when
    /// the ɹ directly precedes a stressed vowel (D-76), or opens its syllable with a w or a j
    /// (D-492).
    ///
    /// - Parameters:
    ///   - word: The word's phonemes.
    ///   - index: Where the ɹ stands.
    /// - Returns: True when a mark stands there.
    private static func isBlocked(_ word: [IPASegment], rhoticAt index: Int) -> Bool {
        (index + 1 < word.count && word[index + 1].isStressedVowel)
            || LegalOnsets.opensAtMark(word, rhoticAt: index)
    }
}
