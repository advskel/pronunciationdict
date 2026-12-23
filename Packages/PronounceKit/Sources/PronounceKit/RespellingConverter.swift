/// Makes the plain-letter respelling of an American English pronunciation, such as PEE-buh-dee.
///
/// It follows `03` §5. A respelling is made only here, and never stored (REQ-RSP-6).
public enum RespellingConverter {
    /// The respelling of a pronunciation (REQ-RSP-1 to -6).
    ///
    /// - Parameter ipa: A valid American English pronunciation, in either form.
    /// - Returns: Its syllables joined with hyphens, words with spaces, and the syllables with
    ///   primary stress in capitals, and which letters have a line under them (D-443).
    public static func respell(_ ipa: AmericanIPA) -> Respelling {
        let words = ipa.words.map { word in
            let (syllables, doubled) = closingConsonants(of: nucleiTakingR(of: word))
            let written = syllables.indices.map { index in
                let letters = letters(of: syllables[index], doubledR: doubled.contains(index))
                // Primary stress, or the only syllable of a one-word pronunciation, is in
                // capitals; secondary stress is not (REQ-RSP-2, D-17, D-18).
                return syllables[index].stress == .primary || ipa.isOneSyllable
                    ? letters.map { $0.uppercased() } : letters
            }
            return Array(written.joined(separator: [RespellingRun("-")]))
        }
        return Respelling(joining: Array(words.joined(separator: [RespellingRun(" ")])))
    }

    /// Moves an ɹ into the stressed nucleus before it where only a secondary stress kept it out.
    ///
    /// In the respelling, when the vowel before the ɹ is stressed, only a primary stress after
    /// the ɹ stops REQ-SYL-2 from taking it (D-134, D-137): *tourism* ˈtʊˌɹɪzəm starts TOOR, as
    /// ˈtʊɹɪzəm does. After an unstressed vowel the ɹ stays where the IPA has it, so
    /// *antirevolution* keeps "tih-rev". Where the stress marks stand in the IPA does not change.
    ///
    /// - Parameter word: The syllables of one word, as the IPA divides them.
    /// - Returns: The syllables as the respelling divides them.
    private static func nucleiTakingR(of word: [Syllable]) -> [Syllable] {
        var syllables = word
        for index in syllables.indices.dropLast() {
            let syllable = syllables[index]
            let next = syllables[index + 1]
            guard syllable.stress != .unstressed, syllable.coda.isEmpty,
                syllable.nucleus.count == 1,
                Syllabifier.vowelsTakingR.contains(syllable.nucleus[0]),
                next.onset == [IPASymbols.rhotic], next.stress == .secondary
            else {
                continue
            }
            syllables[index].nucleus.append(IPASymbols.rhotic)
            syllables[index + 1].onset = []
        }
        return syllables
    }

    /// Moves consonants into stressed syllables for the respelling: REQ-SYL-4, which never takes
    /// h, j, w, or ɹ (D-80) nor the one consonant that opens a syllable with primary stress
    /// (D-214), and the "rr" of D-81.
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
            let next = syllables[index + 1]
            // D-214: the one consonant that begins a syllable with primary stress stays there:
            // Des Moines ˌdɛˈmɔɪn is deh-MOYN.
            let opensPrimary = next.stress == .primary && next.onset.count == 1
            if !RespellingTables.neverTaken.contains(first), !opensPrimary {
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
    private static func letters(of syllable: Syllable, doubledR: Bool) -> [RespellingRun] {
        var runs = consonants(syllable.onset)
        runs.append(RespellingRun(vowel(of: syllable)))
        if syllable.coda == [RespellingTables.sibilant] {
            // An s that alone closes the syllable is "ss" (REQ-RSP-5).
            runs.append(RespellingRun(RespellingTables.lonelySibilant))
        } else if doubledR {
            runs.append(RespellingRun(RespellingTables.doubledR))
        } else {
            runs += consonants(syllable.coda)
        }
        return runs
    }

    /// The letters of the consonants that open or close a syllable (table 5.2).
    ///
    /// ŋ is "n" when k or ɡ follows it in the same syllable, and ð has a line under its letters
    /// (REQ-RSP-5, D-443).
    ///
    /// - Parameter run: The consonants, in order.
    /// - Returns: Their letters.
    private static func consonants(_ run: [String]) -> [RespellingRun] {
        run.indices.map { index in
            let next = run.dropFirst(index + 1).first
            if run[index] == RespellingTables.velarNasal, let next,
                RespellingTables.velarStops.contains(next)
            {
                return RespellingRun(RespellingTables.velarNasalBeforeStop)
            }
            return RespellingRun(
                RespellingTables.consonants[run[index]] ?? run[index],
                isUnderlined: run[index] == RespellingTables.underlined)
        }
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
        guard let letters = table[nucleus] else {
            // A respelling holds plain letters only (D-6): better to stop than to show a symbol.
            preconditionFailure("Table 5.1 has every nucleus of a valid pronunciation")
        }
        return letters
    }
}
