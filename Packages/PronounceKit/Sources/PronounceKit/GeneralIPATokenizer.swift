/// Turns one reading of a General IPA string into the tokens of each word, by the table of `03`
/// §3.1 (REQ-CONV-1).
internal enum GeneralIPATokenizer {
    /// Symbols that are removed: the length mark, the tie bars, the non-syllabic mark, and the
    /// glottal stop.
    private static let removed: Set<Unicode.Scalar> = [
        "\u{02D0}", "\u{0361}", "\u{035C}", "\u{032F}", "ʔ",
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

    /// The letters that may stand in a reading, alone or as part of a two-letter phoneme.
    private static let letters: Set<Unicode.Scalar> = [
        "i", "ɪ", "e", "ɛ", "æ", "ɑ", "ɔ", "o", "ʊ", "u", "ʌ", "ə", "a", "ɝ", "ɚ", "ɜ", "p", "b",
        "t", "d", "k", "ɡ", "f", "v", "θ", "ð", "s", "z", "ʃ", "ʒ", "h", "m", "n", "ŋ", "l", "ɹ",
        "j", "w",
    ]

    /// The syllabic mark, which l, n, m, and ɹ may carry.
    private static let syllabicMark: Unicode.Scalar = "\u{0329}"

    /// The rhotic hook, which only ɜ may carry: ɜ˞ is ɝ.
    private static let rhoticHook: Unicode.Scalar = "\u{02DE}"

    /// The syllabic consonants that become schwa and the consonant.
    private static let syllabicConsonants: Set<String> = ["l", "n", "m"]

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

    /// Applies the table's rows that act on one symbol.
    ///
    /// - Parameter scalars: The reading.
    /// - Returns: Its units.
    /// - Throws: `NotationError.unreadableSymbol` for a symbol the table does not hold.
    private static func units(of scalars: [Unicode.Scalar]) throws(NotationError)
        -> [GeneralIPAUnit]
    {
        var units: [GeneralIPAUnit] = []
        for (index, scalar) in scalars.enumerated() where !removed.contains(scalar) {
            if scalar == syllabicMark || scalar == rhoticHook {
                try mark(scalar, onLastOf: &units)
            } else if let unit = unit(for: scalar) {
                units.append(unit)
            } else {
                // A letter the table does not hold is named with its marks, ç and not c (R1-17).
                throw .unreadableLetter(in: scalars, at: index)
            }
        }
        return units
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
        switch scalar {
        case ".":
            return .boundary

        case " ":
            return .space

        default:
            return letters.contains(scalar) ? .letter(String(scalar)) : nil
        }
    }

    /// Applies a mark to the letter before it: l̩ n̩ m̩ are əl ən əm, ɹ̩ is a syllabic ɹ, and ɜ˞
    /// is ɜ.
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
            guard letter == openMidVowel else {
                throw .unreadableSymbol(String(mark))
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
