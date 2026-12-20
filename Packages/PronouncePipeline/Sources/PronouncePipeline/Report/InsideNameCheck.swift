import PronounceKit

/// The report's check of AI answers against the same name inside a sourced entry (D-366 (v)):
/// how many one-word spellings that the AI answers pronounce also stand as a word inside an
/// entry of several words that another source pronounces, and of those, how many share no
/// consonants with it.
///
/// A word inside an entry is lined up with its pronunciation when the spelling and the
/// pronunciation have as many words, split at spaces. Consonants are compared without stress,
/// word spaces, and vowels, with ɚ and ɝ read as ɹ: *Brannigan* from the AI, ˈbɹænɪɡən, shares
/// them with *Laura Branigan*'s ˈbɹænɪɡən, and would not with ˈbɹænɪdʒən.
internal struct InsideNameCheck: Equatable {
    /// The fewest letters in a word's search key for it to be compared, so that short words
    /// such as *de* and *la* stand for nothing.
    private static let shortestKey = 3

    /// The r-colored vowels, read as the consonant ɹ.
    private static let rColoredVowels: Set<String> = ["ɚ", "ɝ"]

    /// What an r-colored vowel is read as.
    private static let rColoredConsonant = "ɹ"

    /// The AI-answered spellings whose key stands as a word inside a sourced entry.
    internal let compared: Int

    /// Those of them none of whose AI pronunciations has the consonants of one inside.
    internal let differing: Int

    /// Checks a dictionary's entries.
    ///
    /// - Parameter entries: The entries.
    internal init(entries: [Entry]) {
        let generated = PipelineConstants.generated
        var inside: [String: Set<[String]>] = [:]
        for entry in entries {
            let words = entry.spelling.split(separator: " ")
            guard words.count > 1 else {
                continue
            }
            for pronunciation in entry.pronunciations
            where pronunciation.language.isAmericanEnglish
                && !pronunciation.sources.contains(generated)
            {
                let sounds = Self.consonantsByWord(of: pronunciation.ipa)
                guard sounds.count == words.count else {
                    continue
                }
                for (word, consonants) in zip(words, sounds) {
                    let key = SpellingKeys.searchKey(String(word))
                    if key.count >= Self.shortestKey {
                        inside[key, default: []].insert(consonants)
                    }
                }
            }
        }
        var comparedCount = 0
        var differingCount = 0
        for entry in entries where entry.kind != .place && !entry.spelling.contains(" ") {
            let answers = entry.pronunciations.filter { pronunciation in
                pronunciation.language.isAmericanEnglish
                    && pronunciation.sources.contains(generated)
            }
            guard !answers.isEmpty, let references = inside[SpellingKeys.searchKey(entry.spelling)]
            else {
                continue
            }
            comparedCount += 1
            let shared = answers.contains { answer in
                references.contains(Self.consonantsByWord(of: answer.ipa).flatMap(\.self))
            }
            if !shared {
                differingCount += 1
            }
        }
        compared = comparedCount
        differing = differingCount
    }

    /// The consonants of each word of a pronunciation, with ɚ and ɝ as ɹ and other vowels left
    /// out.
    ///
    /// - Parameter ipa: The pronunciation as stored.
    /// - Returns: Each word's consonants, or none when the text cannot be read.
    private static func consonantsByWord(of ipa: String) -> [[String]] {
        guard let read = try? AmericanIPA(ipa, form: .keepingVowelsBeforeR) else {
            return []
        }
        return read.phonemesByWord.map { phonemes in
            phonemes.compactMap { phoneme in
                if rColoredVowels.contains(phoneme) {
                    return rColoredConsonant
                }
                return AmericanIPA.isVowel(phoneme) ? nil : phoneme
            }
        }
    }
}
