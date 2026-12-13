/// Makes the plain-letter respelling of an American English pronunciation, such as PEE-buh-dee.
///
/// It follows `03` §5. A respelling is made only here, and never stored (REQ-RSP-6).
public enum RespellingConverter {
    /// The respelling of a pronunciation (REQ-RSP-1 to -6).
    ///
    /// - Parameter ipa: A valid American English pronunciation, in either form.
    /// - Returns: Its syllables joined with hyphens, words with spaces, and the syllables with
    ///   primary stress in capitals.
    public static func respell(_ ipa: AmericanIPA) -> String {
        let oneSyllable = ipa.words.count == 1 && ipa.words[0].count == 1
        return ipa.words.map { word in
            let (syllables, doubled) = closingConsonants(of: word)
            return syllables.indices.map { index in
                let letters = letters(of: syllables[index], doubledR: doubled.contains(index))
                // Primary stress, or the only syllable of a one-word pronunciation, is in
                // capitals; secondary stress is not (REQ-RSP-2, D-17, D-18).
                return syllables[index].stress == .primary || oneSyllable
                    ? letters.uppercased() : letters
            }
            .joined(separator: "-")
        }
        .joined(separator: " ")
    }

    /// Moves consonants into stressed syllables for the respelling: REQ-SYL-4, which never takes
    /// h, j, w, or ɹ (D-80), and the "rr" of D-81.
    ///
    /// - Parameter word: The syllables of one word.
    /// - Returns: The syllables after the moves, and the positions of the syllables whose
    ///   closing ɹ is written "rr".
    private static func closingConsonants(of word: [Syllable]) -> ([Syllable], Set<Int>) {
        var syllables = word
        var doubled: Set<Int> = []
        for index in syllables.indices.dropLast() {
            let syllable = syllables[index]
            guard syllable.stress != .unstressed, syllable.coda.isEmpty,
                syllable.nucleus.count == 1,
                RespellingTables.shortVowels.contains(syllable.nucleus[0]),
                let first = syllables[index + 1].onset.first
            else {
                continue
            }
            if !RespellingTables.neverTaken.contains(first) {
                // REQ-SYL-4: PIT, not PIH, in epitome.
                syllables[index].coda = [first]
                syllables[index + 1].onset.removeFirst()
            } else if first == IPASymbols.rhotic,
                RespellingTables.vowelsBeforeDoubledR.contains(syllable.nucleus[0]),
                syllables[index + 1].onset.count == 1, syllables[index + 1].stress == .unstressed
            {
                // D-81: marry ˈmæɹi is MARR-ee.
                syllables[index].coda = [first]
                syllables[index + 1].onset.removeFirst()
                doubled.insert(index)
            }
        }
        return (syllables, doubled)
    }

    /// The letters of one syllable, in lower case (REQ-RSP-1, REQ-RSP-3 to -5).
    ///
    /// - Parameters:
    ///   - syllable: The syllable.
    ///   - doubledR: Whether its closing ɹ is written "rr" (D-81).
    /// - Returns: The letters of its opening consonants, nucleus, and closing consonants.
    private static func letters(of syllable: Syllable, doubledR: Bool) -> String {
        var text = syllable.onset.map(consonant).joined()
        text += vowel(of: syllable)
        for (index, phoneme) in syllable.coda.enumerated() {
            let next = index + 1 < syllable.coda.count ? syllable.coda[index + 1] : nil
            if phoneme == RespellingTables.sibilant, syllable.coda.count == 1 {
                text += RespellingTables.lonelySibilant
            } else if phoneme == RespellingTables.velarNasal, let next,
                RespellingTables.velarStops.contains(next)
            {
                text += RespellingTables.velarNasalBeforeStop
            } else if doubledR, phoneme == IPASymbols.rhotic {
                text += RespellingTables.doubledR
            } else {
                text += consonant(phoneme)
            }
        }
        return text
    }

    /// The letters of a syllable's nucleus (table 5.1, REQ-RSP-4).
    ///
    /// - Parameter syllable: The syllable.
    /// - Returns: The nucleus's letters.
    private static func vowel(of syllable: Syllable) -> String {
        let nucleus = syllable.nucleus.joined()
        if nucleus == RespellingTables.eyeVowel {
            let eye = syllable.onset.last.map { $0 == RespellingTables.yod } ?? true
            return eye ? RespellingTables.eyeAlone : RespellingTables.eyeAfterConsonant
        }
        if let fixed = RespellingTables.fixedVowels[nucleus] {
            return fixed
        }
        let table =
            syllable.coda.isEmpty ? RespellingTables.openVowels : RespellingTables.closedVowels
        return table[nucleus] ?? nucleus
    }

    /// The letters of a consonant (table 5.2).
    ///
    /// - Parameter phoneme: The consonant.
    /// - Returns: Its letters.
    private static func consonant(_ phoneme: String) -> String {
        RespellingTables.consonants[phoneme] ?? phoneme
    }
}
