/// Turns one reading of a General IPA string into the tokens of each word, by the table of `03`
/// §3.1 (REQ-CONV-1).
internal enum GeneralIPATokenizer {
    /// Symbols that are removed: the length mark, the tie bars, the non-syllabic mark, and the
    /// aspiration mark ʰ (D-143).
    private static let removed: Set<Unicode.Scalar> = [
        "\u{02D0}", "\u{0361}", "\u{035C}", "\u{032F}", "\u{02B0}",
    ]

    /// Symbols read as another letter or phoneme.
    private static let replaced: [Unicode.Scalar: String] = [
        "g": "ɡ", "r": "ɹ", "ɻ": "ɹ", "ɫ": "l", "ʍ": "w", "ɒ": "ɑ", "ᵻ": "ɪ", "ɨ": "ɪ", "ᵿ": "ʊ",
        "x": "k", "ʧ": "tʃ", "ʤ": "dʒ",
    ]

    /// The stress marks, with `'` and `,` used as stress marks.
    private static let stressMarks: [Unicode.Scalar: Stress] = [
        "ˈ": .primary, "'": .primary, "ˌ": .secondary, ",": .secondary,
    ]

    /// The marks read as a space between words: the linking mark ‿ and the bar | (D-143).
    private static let wordBreaks: Set<Unicode.Scalar> = ["\u{203F}", "|"]

    /// The letters that may stand in a reading, alone or as part of a two-letter phoneme.
    private static let letters: Set<Unicode.Scalar> = [
        "i", "ɪ", "e", "ɛ", "æ", "ɑ", "ɔ", "o", "ʊ", "u", "ʌ", "ə", "a", "ɝ", "ɚ", "ɜ", "p", "b",
        "t", "d", "k", "ɡ", "f", "v", "θ", "ð", "s", "z", "ʃ", "ʒ", "h", "m", "n", "ŋ", "l", "ɹ",
        "j", "w",
    ]

    /// The letters that are vowels, alone or as part of a two-letter vowel.
    private static let vowelLetters: Set<String> = [
        "i", "ɪ", "e", "ɛ", "æ", "ɑ", "ɔ", "o", "ʊ", "u", "ʌ", "ə", "a", "ɝ", "ɚ", "ɜ",
    ]

    /// The syllabic mark, which l, n, m, and ɹ may carry.
    private static let syllabicMark: Unicode.Scalar = "\u{0329}"

    /// The rhotic hook: ɜ˞ is ɝ, and on another vowel it is ɹ (D-143).
    private static let rhoticHook: Unicode.Scalar = "\u{02DE}"

    /// The nasal mark, the tilde above (D-143).
    private static let nasalMark: Unicode.Scalar = "\u{0303}"

    /// The glottal stop: t before a syllabic n, l, or m, and otherwise removed (D-153).
    private static let glottalStop: Unicode.Scalar = "ʔ"

    /// The t that a glottal stop before a syllabic consonant is read as (D-153).
    private static let glottalT = "t"

    /// The consonants after which a nasal mark is dropped (D-143).
    private static let nasalConsonants: Set<String> = ["m", "n", "ŋ"]

    /// The nasal vowels read as a vowel and n where no nasal consonant follows (D-143, `03`
    /// §3.4); ɒ̃ arrives as ɑ̃.
    private static let nasalVowelsWithN: Set<String> = ["ɑ", "æ"]

    /// The n that a nasal vowel is read with (D-143).
    private static let nasalN = "n"

    /// The o that is read as ɔ before ɹ (D-143).
    private static let closeMidO = "o"

    /// The ɔ that o before ɹ is read as (D-143).
    private static let openMidO = "ɔ"

    /// The syllabic consonants that become schwa and the consonant.
    private static let syllabicConsonants: Set<String> = ["l", "n", "m"]

    /// The first vowels of the centering pairs ɪə, ɛə, ʊə, read with a following ɹ as that vowel
    /// and ɹ: *Saoirse* /ˈsɪəɹʃə/ is ˈsɪɹʃə (D-216).
    private static let centeringVowels: Set<String> = ["ɪ", "ɛ", "ʊ"]

    /// How many units a centering pair and its ɹ use (D-216).
    private static let centeringLength = 3

    /// The vowels that take ɹ for a following ɚ: ɪɚ is ɪɹ, and so on.
    private static let vowelsBeforeRColored: Set<String> = ["ɪ", "ɛ", "ʊ", "ɔ", "ɑ"]

    /// The ɜ that table 2.1 writes as ɝ.
    private static let openMidVowel = "ɜ"

    /// The h of hw, which is read as w.
    private static let breathyH = "h"

    /// The w that hw and ʍ are read as.
    private static let labialW = "w"

    /// How many units a pair of letters read together uses.
    private static let pairLength = 2

    /// Reads one reading into the tokens of each word.
    ///
    /// - Parameter scalars: The reading, without delimiters or parentheses.
    /// - Returns: The tokens of each word.
    /// - Throws: `NotationError.unreadableSymbol` for a symbol the table does not hold.
    internal static func words(of scalars: [Unicode.Scalar]) throws(NotationError)
        -> [[IPAToken]]
    {
        let units = try Self.units(of: scalars)
        var words: [[IPAToken]] = []
        for word in units.split(separator: .space) {
            words.append(try tokens(of: Array(word)))
        }
        return words
    }

    /// Applies the table's rows that act on one symbol, and those that look at the next one.
    ///
    /// - Parameter scalars: The reading.
    /// - Returns: Its units.
    /// - Throws: `NotationError.unreadableSymbol` for a symbol the table does not hold.
    private static func units(of scalars: [Unicode.Scalar]) throws(NotationError)
        -> [GeneralIPAUnit]
    {
        var units: [GeneralIPAUnit] = []
        // Where each nasal vowel stands among the units, and among the scalars (D-143).
        var nasals: [(unit: Int, scalar: Int)] = []
        var lastLetter = 0
        for (index, scalar) in scalars.enumerated() where !removed.contains(scalar) {
            if scalar == glottalStop {
                // ʔ before a syllabic n, l, or m is t, and is removed elsewhere (D-153).
                if isBeforeSyllabicConsonant(scalars, at: index) {
                    units.append(.letter(glottalT))
                }
            } else if scalar == nasalMark {
                guard case .letter = units.last else {
                    throw .unreadableSymbol(String(scalar))
                }
                nasals.append((units.count - 1, lastLetter))
            } else if scalar == syllabicMark || scalar == rhoticHook {
                try mark(scalar, onLastOf: &units)
            } else if let unit = unit(for: scalar) {
                units.append(unit)
                lastLetter = index
            } else {
                // A letter the table does not hold is named with its marks, ç and not c (R1-17).
                throw .unreadableLetter(in: scalars, at: index)
            }
        }
        for nasal in nasals.reversed() {
            try readNasal(at: nasal.unit, in: &units, scalars: scalars, letterAt: nasal.scalar)
        }
        return withOpenMidOBeforeRhotic(units)
    }

    /// Whether a glottal stop stands directly before a syllabic n, l, or m (D-153).
    ///
    /// - Parameters:
    ///   - scalars: The reading.
    ///   - index: Where the glottal stop stands.
    /// - Returns: True when the next scalar is n, l, or m and the one after it the syllabic mark.
    private static func isBeforeSyllabicConsonant(_ scalars: [Unicode.Scalar], at index: Int)
        -> Bool
    {
        let next = Array(scalars[(index + 1)...].prefix(pairLength))
        return next.count == pairLength && syllabicConsonants.contains(String(next[0]))
            && next[1] == syllabicMark
    }

    /// Reads a vowel that carries the nasal mark (D-143): the mark is dropped before m, n, or ŋ;
    /// elsewhere ɑ̃ and ɒ̃ are ɑn and æ̃ is æn, as `03` §3.4 reads them.
    ///
    /// - Parameters:
    ///   - index: Where the vowel stands among the units.
    ///   - units: The units, changed in place.
    ///   - scalars: The reading, for naming a symbol that is refused.
    ///   - letterIndex: Where the vowel stands among the scalars.
    /// - Throws: `NotationError.unreadableSymbol` with the letter and its marks for any other
    ///   nasal vowel.
    private static func readNasal(
        at index: Int,
        in units: inout [GeneralIPAUnit],
        scalars: [Unicode.Scalar],
        letterAt letterIndex: Int
    ) throws(NotationError) {
        guard case .letter(let letter) = units[index], vowelLetters.contains(letter) else {
            throw .unreadableLetter(in: scalars, at: letterIndex)
        }
        let next = units[(index + 1)...].first { unit in
            switch unit {
            case .boundary, .stress:
                false

            default:
                true
            }
        }
        if case .letter(let consonant) = next, nasalConsonants.contains(consonant) {
            return
        }
        guard nasalVowelsWithN.contains(letter) else {
            throw .unreadableLetter(in: scalars, at: letterIndex)
        }
        units.insert(.letter(nasalN), at: index + 1)
    }

    /// Reads o directly before ɹ as ɔ (D-143); bare o elsewhere stays unreadable.
    ///
    /// - Parameter units: The reading's units.
    /// - Returns: The units with each such o read as ɔ.
    private static func withOpenMidOBeforeRhotic(_ units: [GeneralIPAUnit]) -> [GeneralIPAUnit] {
        var result = units
        for index in units.indices.dropLast()
        where units[index] == .letter(closeMidO) && units[index + 1] == .letter(IPASymbols.rhotic) {
            result[index] = .letter(openMidO)
        }
        return result
    }

    /// Reads one symbol that stands alone.
    ///
    /// - Parameter scalar: The symbol.
    /// - Returns: Its unit, or nil for a symbol the table does not hold.
    private static func unit(for scalar: Unicode.Scalar) -> GeneralIPAUnit? {
        if let stress = stressMarks[scalar] {
            return .stress(stress)
        }
        if let replacement = replaced[scalar] {
            return .letter(replacement)
        }
        if wordBreaks.contains(scalar) {
            return .space
        }
        switch scalar {
        case ".":
            return .boundary

        case " ":
            return .space

        default:
            return letters.contains(scalar) ? .letter(String(scalar)) : nil
        }
    }

    /// Applies a mark to the letter before it: l̩ n̩ m̩ are əl ən əm, ɹ̩ is a syllabic ɹ, ɜ˞ is
    /// ɜ, and ˞ on another vowel is ɹ (D-143).
    ///
    /// - Parameters:
    ///   - mark: The syllabic mark or the rhotic hook.
    ///   - units: The units so far, whose last one carries the mark.
    /// - Throws: `NotationError.unreadableSymbol` with the mark when nothing may carry it.
    private static func mark(_ mark: Unicode.Scalar, onLastOf units: inout [GeneralIPAUnit])
        throws(NotationError)
    {
        guard case .letter(let letter) = units.last else {
            throw .unreadableSymbol(String(mark))
        }
        if mark == rhoticHook {
            // ɜ˞ is ɜ, which table 2.1 writes as ɝ; on another vowel the hook is ɹ (D-143).
            guard vowelLetters.contains(letter) else {
                throw .unreadableSymbol(String(mark))
            }
            if letter != openMidVowel {
                units.append(.letter(IPASymbols.rhotic))
            }
            return
        }
        if syllabicConsonants.contains(letter) {
            units.removeLast()
            units += [.letter(IPASymbols.schwa), .letter(letter)]
        } else if letter == IPASymbols.rhotic {
            units[units.index(before: units.endIndex)] = .syllabicRhotic
        } else {
            throw .unreadableSymbol(String(mark))
        }
    }

    /// Joins one word's letters into phonemes, greedily, never across a dot (REQ-IPA-3).
    ///
    /// - Parameter units: The word's units.
    /// - Returns: Its tokens.
    /// - Throws: `NotationError.unreadableSymbol` for a letter that is no phoneme alone.
    private static func tokens(of units: [GeneralIPAUnit]) throws(NotationError) -> [IPAToken] {
        var tokens: [IPAToken] = []
        var isStressPending = false
        var index = 0
        while index < units.count {
            switch units[index] {
            case .stress(let stress):
                tokens.append(.stress(stress))
                isStressPending = true

            case .syllabicRhotic:
                // ɹ̩ is ɝ if stressed, else ɚ.
                let vowel = isStressPending ? IPASymbols.rColoredVowel : IPASymbols.rColoredSchwa
                tokens.append(.phoneme(vowel))
                isStressPending = false

            case .letter(let letter):
                let (phonemes, used) = try Self.phonemes(at: index, startingWith: letter, in: units)
                tokens += phonemes.map(IPAToken.phoneme)
                if phonemes.contains(where: IPASymbols.isVowel) {
                    isStressPending = false
                }
                index += used - 1

            case .boundary, .space:
                break
            }
            index += 1
        }
        return tokens
    }

    /// Reads the phoneme that starts at a letter.
    ///
    /// - Parameters:
    ///   - index: Where the letter stands.
    ///   - letter: The letter.
    ///   - units: The word's units.
    /// - Returns: The phonemes read, and how many units they used.
    /// - Throws: `NotationError.unreadableSymbol` for a letter that is no phoneme alone.
    private static func phonemes(
        at index: Int, startingWith letter: String, in units: [GeneralIPAUnit]
    ) throws(NotationError) -> ([String], Int) {
        let next = letterAt(index + 1, in: units)
        if let next {
            if IPASymbols.twoLetterPhonemes.contains(letter + next) {
                return ([letter + next], Self.pairLength)
            }
            // D-216: ɪər, ɛər, ʊər are ɪɹ, ɛɹ, ʊɹ.
            if centeringVowels.contains(letter), next == IPASymbols.schwa,
                letterAt(index + Self.pairLength, in: units) == IPASymbols.rhotic
            {
                return ([letter, IPASymbols.rhotic], Self.centeringLength)
            }
            if letter == breathyH, next == labialW {
                return ([labialW], Self.pairLength)
            }
            if vowelsBeforeRColored.contains(letter), next == IPASymbols.rColoredSchwa {
                return ([letter, IPASymbols.rhotic], Self.pairLength)
            }
        }
        guard IPASymbols.isVowel(letter) || IPASymbols.consonants.contains(letter) else {
            throw .unreadableSymbol(letter)
        }
        return ([letter], 1)
    }

    /// The letter at an index, if a letter stands there.
    ///
    /// - Parameters:
    ///   - index: The index.
    ///   - units: The word's units.
    /// - Returns: The letter, or nil for anything else or past the end.
    private static func letterAt(_ index: Int, in units: [GeneralIPAUnit]) -> String? {
        guard index < units.count, case .letter(let letter) = units[index] else {
            return nil
        }
        return letter
    }
}
