/// A plain-letter respelling key, in which two sources write their pronunciations (`03` §3.6).
///
/// Say How? and VOA use one each. Words are split at spaces and syllables at hyphens. A
/// syllable in capitals is stressed, and every stressed syllable of a word is a primary stress
/// (D-174). Each syllable is read by taking
/// the longest spelling of the table first; a syllable that does not parse rejects the whole
/// respelling, since the keys are informal and a reader never guesses.
internal struct RespellingKey: Sendable {
    /// The letters that are neither capitals nor small letters for telling stress: the schwas,
    /// which have no capital in these keys (D-174).
    private static let caseless: Set<Character> = ["ə", "\u{01DD}", "\u{04D9}"]

    /// The character between syllables.
    private static let syllableSeparator: Character = "-"

    /// The spellings and what each reads as.
    private let spellings: [String: KeySound]

    /// The number of letters of the longest spelling.
    private let longest: Int

    /// What a syllable reads as when it is only these letters, as VOA's lone *a* is eɪ (D-173).
    private let wholeSyllables: [String: KeySound]

    /// What a vowel letter reads as before a consonant letter of `closingLetters` in its
    /// syllable, as VOA's *SAM* (D-173); empty for a key without the rule.
    private let shortVowels: [Character: KeySound]

    /// The consonant letters after which a vowel letter reads as `shortVowels` say.
    private let closingLetters: Set<Character>

    /// What a vowel letter reads as at the end of a syllable, as VOA's *mo* (D-173).
    private let syllableEnds: [Character: KeySound]

    /// Makes a key.
    ///
    /// - Parameters:
    ///   - spellings: The spellings and what each reads as.
    ///   - wholeSyllables: What a syllable of exactly these letters reads as.
    ///   - shortVowels: What a vowel letter reads as before a closing consonant letter.
    ///   - closingLetters: The consonant letters that close a syllable for `shortVowels`.
    ///   - syllableEnds: What a vowel letter reads as at the end of a syllable.
    internal init(
        spellings: [String: KeySound],
        wholeSyllables: [String: KeySound],
        shortVowels: [Character: KeySound],
        closingLetters: Set<Character>,
        syllableEnds: [Character: KeySound]
    ) {
        self.spellings = spellings
        self.longest = spellings.keys.map(\.count).max() ?? 0
        self.wholeSyllables = wholeSyllables
        self.shortVowels = shortVowels
        self.closingLetters = closingLetters
        self.syllableEnds = syllableEnds
    }

    /// Whether a syllable is in capitals.
    ///
    /// - Parameter syllable: The syllable as written.
    /// - Returns: True when its letters are capitals.
    /// - Throws: `NotationError.mixedCaseSyllable` when it has both capitals and small letters.
    private static func isStressed(_ syllable: Substring) throws(NotationError) -> Bool {
        let cased = syllable.filter { !caseless.contains($0) }
        let hasCapital = cased.contains(where: \.isUppercase)
        guard !hasCapital || !cased.contains(where: \.isLowercase) else {
            throw .mixedCaseSyllable(String(syllable))
        }
        return hasCapital
    }

    /// The phonemes with n before k read as ŋ, as in *bank* (D-174).
    ///
    /// - Parameter phonemes: A syllable's phonemes.
    /// - Returns: The phonemes.
    private static func velarized(_ phonemes: [String]) -> [String] {
        var result = phonemes
        for index in result.indices.dropLast() where result[index] == "n" {
            if result[index + 1] == "k" {
                result[index] = "ŋ"
            }
        }
        return result
    }

    /// Reads a respelling, such as `fehr-HAHT ah-BAHSS`.
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.unreadableSymbol` with the letter a syllable cannot read,
    ///   `.mixedCaseSyllable` or `.emptySyllable`, and `.invalid` when the phonemes cannot be
    ///   normalized.
    internal func read(_ text: String) throws(NotationError) -> AmericanIPA {
        var words: [[IPAToken]] = []
        let composed = text.precomposedStringWithCanonicalMapping
        for word in composed.split(whereSeparator: \.isWhitespace) {
            words.append(try tokens(of: word))
        }
        do {
            return try AmericanIPA(tokens: words)
        } catch {
            throw .invalid(error)
        }
    }

    /// Reads one word into its tokens.
    ///
    /// A consonant written at the end of one syllable and again at the start of the next is one
    /// (D-174).
    ///
    /// - Parameter word: The word, syllables joined by hyphens.
    /// - Returns: Its tokens.
    /// - Throws: `NotationError` for a syllable that does not parse.
    private func tokens(of word: Substring) throws(NotationError) -> [IPAToken] {
        var tokens: [IPAToken] = []
        var previous: String?
        let syllables = word.split(
            separator: Self.syllableSeparator, omittingEmptySubsequences: false)
        for syllable in syllables {
            guard !syllable.isEmpty else {
                throw .emptySyllable
            }
            let isStressed = try Self.isStressed(syllable)
            var phonemes = try self.phonemes(of: syllable.lowercased(), isStressed: isStressed)
            if let first = phonemes.first, first == previous, !AmericanIPA.isVowel(first) {
                phonemes.removeFirst()
            }
            // D-174: a capitalized syllable without a vowel adds no stress of its own.
            if isStressed, phonemes.contains(where: AmericanIPA.isVowel) {
                tokens.append(.stress(.primary))
            }
            tokens += phonemes.map(IPAToken.phoneme)
            previous = phonemes.last ?? previous
        }
        return tokens
    }

    /// Reads one syllable into its phonemes.
    ///
    /// A consonant written twice in a row is one, and n before k is ŋ (D-174).
    ///
    /// - Parameters:
    ///   - syllable: The syllable in small letters.
    ///   - isStressed: Whether it is stressed.
    /// - Returns: Its phonemes.
    /// - Throws: `NotationError.unreadableSymbol` with the first letter it cannot read.
    private func phonemes(of syllable: String, isStressed: Bool) throws(NotationError)
        -> [String]
    {
        if let whole = wholeSyllables[syllable] {
            return whole.phonemes(isStressed: isStressed)
        }
        let letters = Array(syllable)
        var phonemes: [String] = []
        var index = 0
        while index < letters.count {
            let sound = try self.sound(in: letters, at: index)
            for phoneme in sound.sound.phonemes(isStressed: isStressed) {
                if let last = phonemes.last, last == phoneme, !AmericanIPA.isVowel(phoneme) {
                    continue
                }
                phonemes.append(phoneme)
            }
            index += sound.length
        }
        return Self.velarized(phonemes)
    }

    /// The sound that begins at one letter of a syllable.
    ///
    /// - Parameters:
    ///   - letters: The syllable's letters.
    ///   - index: Where the sound begins.
    /// - Returns: The sound and how many letters it takes.
    /// - Throws: `NotationError.unreadableSymbol` with the letter when no spelling begins there.
    private func sound(in letters: [Character], at index: Int) throws(NotationError)
        -> (sound: KeySound, length: Int)
    {
        let available = min(longest, letters.count - index)
        for length in stride(from: available, through: 1, by: -1) {
            let spelling = String(letters[index..<(index + length)])
            if let sound = spellings[spelling] {
                return (sound, length)
            }
        }
        let letter = letters[index]
        let next = index + 1
        if let short = shortVowels[letter], next < letters.count,
            closingLetters.contains(letters[next])
        {
            return (short, 1)
        }
        if let end = syllableEnds[letter], next == letters.count {
            return (end, 1)
        }
        throw .unreadableSymbol(String(letter))
    }
}
