/// A plain-letter respelling key, in which two sources write their pronunciations (`03` §3.6).
///
/// Say How? and VOA use one each. Words are split at spaces and syllables at hyphens. A
/// syllable in capitals is stressed, and every stressed syllable of a word is a primary stress
/// (D-174). Each syllable is read by taking the longest spelling of the table first; a syllable
/// that does not parse, or that reads as no English syllable, rejects the whole respelling,
/// since the keys are informal and a reader never guesses (D-197).
internal struct RespellingKey: Sendable {
    /// The letters that are neither capitals nor small letters for telling stress: the schwas,
    /// which have no capital in these keys (D-174).
    private static let caseless: Set<Character> = ["ə", "\u{01DD}", "\u{04D9}"]

    /// The character between syllables.
    private static let syllableSeparator: Character = "-"

    /// The phoneme h, which only a vowel or the start of a syllable may stand before (D-197).
    private static let breathyH = "h"

    /// The letter y, which a key may read as a vowel when a syllable has no other (D-197).
    private static let letterY: Character = "y"

    /// The most vowels one syllable holds (REQ-SYL-1).
    private static let vowelsInSyllable = 1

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

    /// What y after a consonant reads as when it is a syllable's only vowel, as in VOA's *DRY*
    /// (D-197); nil for a key in which y is always a consonant.
    private let syllabicY: KeySound?

    /// Makes a key.
    ///
    /// - Parameters:
    ///   - spellings: The spellings and what each reads as.
    ///   - wholeSyllables: What a syllable of exactly these letters reads as.
    ///   - shortVowels: What a vowel letter reads as before a closing consonant letter.
    ///   - closingLetters: The consonant letters that close a syllable for `shortVowels`.
    ///   - syllableEnds: What a vowel letter reads as at the end of a syllable.
    ///   - syllabicY: What y reads as when it is a syllable's only vowel, or nil.
    internal init(
        spellings: [String: KeySound],
        wholeSyllables: [String: KeySound],
        shortVowels: [Character: KeySound],
        closingLetters: Set<Character>,
        syllableEnds: [Character: KeySound],
        syllabicY: KeySound?
    ) {
        self.spellings = spellings
        self.longest = spellings.keys.map(\.count).max() ?? 0
        self.wholeSyllables = wholeSyllables
        self.shortVowels = shortVowels
        self.closingLetters = closingLetters
        self.syllableEnds = syllableEnds
        self.syllabicY = syllabicY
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

    /// Whether a syllable's phonemes can be one English syllable (D-197): at most one vowel, and
    /// no h after a consonant (*who* is w, h, oʊ).
    ///
    /// - Parameter phonemes: The syllable's phonemes.
    /// - Returns: True when they can.
    private static func isSyllable(_ phonemes: [String]) -> Bool {
        guard phonemes.count(where: AmericanIPA.isVowel) <= vowelsInSyllable else {
            return false
        }
        return !zip(phonemes, phonemes.dropFirst()).contains { previous, phoneme in
            phoneme == breathyH && !AmericanIPA.isVowel(previous)
        }
    }

    /// Reads a respelling, such as `fehr-HAHT ah-BAHSS`.
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.unreadableSymbol` with the letter a syllable cannot read,
    ///   `.unreadableSyllable` for one that reads as no English syllable, `.mixedCaseSyllable`
    ///   or `.emptySyllable`, and `.invalid` when the phonemes cannot be normalized.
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
    /// A consonant phoneme that ends one syllable and starts the next is one (D-174). An h that
    /// starts a syllable after a consonant at a hyphen, with no vowel before that consonant in
    /// the word, would share an onset with it, so it rejects the word (*SH-HOW*, D-197).
    ///
    /// - Parameter word: The word, syllables joined by hyphens.
    /// - Returns: Its tokens.
    /// - Throws: `NotationError` for a syllable that does not parse.
    private func tokens(of word: Substring) throws(NotationError) -> [IPAToken] {
        var tokens: [IPAToken] = []
        var previous: String?
        var hasVowel = false
        let syllables = word.split(
            separator: Self.syllableSeparator, omittingEmptySubsequences: false)
        for syllable in syllables {
            guard !syllable.isEmpty else {
                throw .emptySyllable
            }
            let isStressed = try Self.isStressed(syllable)
            var phonemes = try self.phonemes(of: syllable, isStressed: isStressed)
            if let previous, !hasVowel, !AmericanIPA.isVowel(previous),
                phonemes.first == Self.breathyH
            {
                throw .unreadableSyllable(String(syllable))
            }
            if let first = phonemes.first, first == previous, !AmericanIPA.isVowel(first) {
                phonemes.removeFirst()
            }
            let hasOwnVowel = phonemes.contains(where: AmericanIPA.isVowel)
            // D-174: a capitalized syllable without a vowel adds no stress of its own.
            if isStressed, hasOwnVowel {
                tokens.append(.stress(.primary))
            }
            tokens += phonemes.map(IPAToken.phoneme)
            previous = phonemes.last ?? previous
            hasVowel = hasVowel || hasOwnVowel
        }
        return tokens
    }

    /// Reads one syllable into its phonemes.
    ///
    /// A consonant phoneme read twice in a row is one, whether its letters were doubled
    /// (*JEFF*) or two spellings give it (x then s gives k, s), and n before k is ŋ (D-174). A
    /// syllable with no vowel reads a y after a consonant as `syllabicY`, when the key has it
    /// (D-197): *DRY* is dɹaɪ, but a syllable that is only *Y* is the consonant j (*hahv-Y-AIR*).
    ///
    /// - Parameters:
    ///   - syllable: The syllable as written.
    ///   - isStressed: Whether it is stressed.
    /// - Returns: Its phonemes.
    /// - Throws: `NotationError.unreadableSymbol` with the first letter it cannot read, and
    ///   `.unreadableSyllable` when its phonemes are no English syllable (D-197).
    private func phonemes(of syllable: Substring, isStressed: Bool) throws(NotationError)
        -> [String]
    {
        let small = syllable.lowercased()
        if let whole = wholeSyllables[small] {
            return whole.phonemes(isStressed: isStressed)
        }
        var phonemes = try self.phonemes(
            of: Array(small), isStressed: isStressed, readsYAsVowel: false)
        if syllabicY != nil, small.dropFirst().contains(Self.letterY),
            !phonemes.contains(where: AmericanIPA.isVowel)
        {
            phonemes = try self.phonemes(
                of: Array(small), isStressed: isStressed, readsYAsVowel: true)
        }
        guard Self.isSyllable(phonemes) else {
            throw .unreadableSyllable(String(syllable))
        }
        return phonemes
    }

    /// Reads one syllable's letters into phonemes, longest spelling first.
    ///
    /// - Parameters:
    ///   - letters: The syllable's letters, in small letters.
    ///   - isStressed: Whether it is stressed.
    ///   - readsYAsVowel: Whether a y after another letter is read as `syllabicY`.
    /// - Returns: Its phonemes.
    /// - Throws: `NotationError.unreadableSymbol` with the first letter it cannot read.
    private func phonemes(of letters: [Character], isStressed: Bool, readsYAsVowel: Bool)
        throws(NotationError) -> [String]
    {
        var phonemes: [String] = []
        var index = 0
        while index < letters.count {
            let sound: (sound: KeySound, length: Int)
            if readsYAsVowel, index > 0, letters[index] == Self.letterY, let syllabicY {
                sound = (syllabicY, 1)
            } else {
                sound = try self.sound(in: letters, at: index)
            }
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
