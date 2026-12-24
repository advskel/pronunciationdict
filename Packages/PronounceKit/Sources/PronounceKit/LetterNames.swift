/// One word of a spelling read by the names of its letters (REQ-IPA-11, P-CONV-3): *DNA*, *PhD*,
/// *TVs*, *R&D*, *K2*.
internal struct LetterNames {
    /// One sound of a pronunciation.
    private struct Sound {
        /// The phoneme.
        let phoneme: String

        /// The stress of a vowel; nil for a consonant and for the ɹ a vowel took (REQ-SYL-2).
        let stress: Stress?
    }

    /// The names of each letter, digit, or ampersand of the word, in order.
    private let names: [[[String]]]

    /// Whether the word ends in the small s of a plural, *TVs*, which has no name of its own.
    private let isPlural: Bool

    /// Whether the word is written as initialisms are, with a second capital or a period, and not
    /// as a word is: *DNA*, *mRNA*, and *a.m.*, but not *emu* or *Io*.
    private let isWrittenApart: Bool

    /// Reads a word of a spelling: nil when it has a letter or a digit without a name, fewer than
    /// two names, or no plural's s.
    ///
    /// Marks, such as the period of *a.m.* and the hyphen of *D-C*, are passed over.
    ///
    /// - Parameters:
    ///   - word: The word.
    ///   - isPlural: Whether to take its last letter as a plural's s.
    internal init?(_ word: String, isPlural: Bool) {
        var letters = SpellingKeys.withoutAccents(word).filter { character in
            KitConstants.letterNames[character] != nil
                || !SpellingKeys.searchKey(String(character)).isEmpty
        }
        guard !isPlural || letters.popLast() == KitConstants.pluralLetter else {
            return nil
        }
        let found = letters.compactMap { KitConstants.letterNames[Character($0.lowercased())] }
        guard found.count == letters.count, found.count > 1 else {
            return nil
        }
        names = found
        self.isPlural = isPlural
        isWrittenApart =
            letters.count(where: \.isUppercase) > 1 || word.contains(where: SpellingKeys.isPeriod)
    }

    /// How many phonemes each name takes, when names make up a pronunciation.
    ///
    /// A name of several variants takes the first with which the rest fits too.
    ///
    /// - Parameters:
    ///   - names: The names, each with its variants.
    ///   - phonemes: The pronunciation's phonemes.
    ///   - rest: What may be left after the last name.
    /// - Returns: The counts; none when they do not.
    private static func counts(
        of names: ArraySlice<[[String]]>, in phonemes: ArraySlice<String>, rest: Set<[String]>
    ) -> [Int] {
        let later = names.dropFirst()
        for name in names.first ?? [] where phonemes.starts(with: name) {
            let left = phonemes.dropFirst(name.count)
            guard !later.isEmpty else {
                if rest.contains(Array(left)) {
                    return [name.count]
                }
                continue
            }
            let others = counts(of: later, in: left, rest: rest)
            if !others.isEmpty {
                return [name.count] + others
            }
        }
        return []
    }

    /// The sounds of a word's syllables.
    ///
    /// - Parameter syllables: The syllables.
    /// - Returns: The sounds, in order.
    private static func sounds(of syllables: [Syllable]) -> [Sound] {
        syllables.flatMap { syllable in
            syllable.onset.map { Sound(phoneme: $0, stress: nil) }
                + syllable.nucleus.enumerated().map { place, phoneme in
                    Sound(phoneme: phoneme, stress: place == 0 ? syllable.stress : nil)
                }
                + syllable.coda.map { Sound(phoneme: $0, stress: nil) }
        }
    }

    /// The word's pronunciation with each name a word of its own, when it is made of the names.
    ///
    /// Each name keeps its stress, but only the last of several primary stresses stays: *MIT*
    /// ˈɛˈmaɪˈti is ˌɛm ˌaɪ ˈti. A word that is not written as an initialism is one only when its
    /// last letter has the primary stress, as an initialism's has: *ok* oʊˈkeɪ, but not the bird
    /// *emu*, ˈiɛˌmju, or the moon *Io*, ˈaɪoʊ.
    ///
    /// - Parameter syllables: The word's syllables.
    /// - Returns: The tokens of each name; none when the word is not said so.
    internal func tokens(of syllables: [Syllable]) -> [[IPAToken]] {
        let sounds = Self.sounds(of: syllables)
        let rest: Set<[String]> = isPlural ? KitConstants.pluralSounds : [[]]
        let counts = Self.counts(of: names[...], in: sounds.map(\.phoneme)[...], rest: rest)
        guard !counts.isEmpty else {
            return []
        }
        var parts: [[Sound]] = []
        var start = 0
        for count in counts {
            parts.append(Array(sounds[start..<start + count]))
            start += count
        }
        parts[parts.count - 1] += sounds[start...]
        let main = parts.lastIndex { part in part.contains { $0.stress == .primary } }
        guard isWrittenApart || main == parts.count - 1 else {
            return []
        }
        return parts.enumerated().map { place, part in
            part.flatMap { sound -> [IPAToken] in
                switch sound.stress {
                case .primary:
                    [.stress(place == main ? .primary : .secondary), .phoneme(sound.phoneme)]

                case .secondary:
                    [.stress(.secondary), .phoneme(sound.phoneme)]

                case .unstressed, .none:
                    [.phoneme(sound.phoneme)]
                }
            }
        }
    }
}
