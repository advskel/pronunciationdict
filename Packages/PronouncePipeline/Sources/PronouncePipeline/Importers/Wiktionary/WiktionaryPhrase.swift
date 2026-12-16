import PronounceKit

/// Tells a Wiktionary pronunciation of only part of a phrase from one of the whole (D-200).
///
/// The extract often splits a phrase's pronunciation into one sound for each word, and each part
/// would otherwise be taken as the whole headword (*diabetes mellitus* /ˈmɛlɪtəs/).
internal enum WiktionaryPhrase {
    /// Whether a reading gives only part of a headword of several words (D-200).
    ///
    /// It does when it has fewer words than the headword and is at least
    /// `PipelineConstants.phraseSyllableShortfall` syllables short of the headword's vowel-letter
    /// groups, or when its first sound cannot begin the headword's first word by table 3.1 of
    /// `05`. A phrase said as one word, *ice cream* /ˈaɪskɹim/, is neither.
    /// A word's silent final e is not counted (D-233), so *horse race* /ˈhɔɹsɹeɪs/ is kept.
    ///
    /// - Parameters:
    ///   - reading: The American reading.
    ///   - headword: The headword.
    /// - Returns: True when the reading is only part of the phrase.
    internal static func isPartial(_ reading: AmericanIPA, of headword: String) -> Bool {
        let words =
            headword
            .split(separator: " ")
            .map { word in SpellingKeys.searchKey(String(word)).filter(\.isLetter) }
            .filter { !$0.isEmpty }
        let spoken = reading.phonemesByWord
        guard words.count > 1, spoken.count < words.count, let firstWord = words.first,
            let firstSound = spoken.first?.first
        else {
            return false
        }
        let groups = words.map(spokenVowelGroups).reduce(0, +)
        let syllables = reading.syllableCounts.reduce(0, +)
        if groups - syllables >= PipelineConstants.phraseSyllableShortfall {
            return true
        }
        return !PronouncedPart.canBegin(firstWord, firstSound: firstSound)
    }

    /// The vowel-letter groups of a word, without its silent final e (D-233): a final e after a
    /// consonant letter, in a word with another vowel group, is not counted, as table 3.3 of `05`
    /// skips it (*horse*, *ice*, *age* have one; *the* and *be* keep theirs).
    ///
    /// - Parameter letters: The word's folded letters.
    /// - Returns: The count.
    internal static func spokenVowelGroups(_ letters: String) -> Int {
        let groups = PronouncedPart.vowelGroups(letters)
        let silentE = PipelineConstants.silentFinalE
        guard groups > 1, letters.hasSuffix(silentE),
            let before = letters.dropLast(silentE.count).last,
            !PipelineConstants.vowelLetters.contains(before)
        else {
            return groups
        }
        return groups - 1
    }
}
