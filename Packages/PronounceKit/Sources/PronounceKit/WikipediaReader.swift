/// Reads Wikipedia's accent-neutral code, the parameters of `{{IPAc-en}}`, into American English
/// IPA (`03` §3.4, REQ-CONV-4).
///
/// Each parameter is one symbol of Wikipedia's module, or one of its aliases (`WikipediaSymbols`),
/// matched whole. A template holds one or more variants separated by `,_` (D-161).
public enum WikipediaReader {
    /// The separator of two variants in one template (D-161).
    public static let variantSeparator = ",_"

    /// The symbols that mark a partial pronunciation: omitted syllables and an omitted middle
    /// (D-161).
    private static let partialMarks: Set<String> = ["-", "..."]

    /// The symbols that separate words (D-161).
    private static let wordSpaces: Set<String> = ["_", "nbsp"]

    /// The symbols that are read as nothing: a syllable boundary, which only keeps phonemes apart,
    /// the morpheme break, and the prosodic breaks (`03` §3.4).
    private static let silent: Set<String> = [".", "#", "!", "!!", "ʔ"]

    /// The parentheses of an optional part.
    private static let openPart = "("

    /// The closing parenthesis of an optional part.
    private static let closePart = ")"

    /// How many bits below the width of an integer the count of optional parts is capped, so
    /// that shifting 1 by it cannot overflow.
    private static let shiftMargin = 2

    /// The stress marks.
    private static let stressMarks: [String: Stress] = ["ˈ": .primary, "ˌ": .secondary]

    /// The words in which ɒr is ɑɹ, by their search key (`03` §3.4).
    private static let lotBeforeRWords: Set<String> = [
        "borrow", "morrow", "sorrow", "sorry", "tomorrow",
    ]

    /// The American reading of each symbol of `03` §3.4 that is not itself an American phoneme;
    /// a stress mark in a value applies to the next vowel (D-161).
    private static let readings: [String: [IPAToken]] = [
        "r": [.phoneme("ɹ")], "hw": [.phoneme("w")], "x": [.phoneme("k")],
        "tj": [.phoneme("t")], "dj": [.phoneme("d")], "nj": [.phoneme("n")],
        "lj": [.phoneme("l")], "sj": [.phoneme("s")], "zj": [.phoneme("z")],
        "θj": [.phoneme("θ")], "iː": [.phoneme("i")], "uː": [.phoneme("u")],
        "ɑː": [.phoneme("ɑ")], "ɔː": [.phoneme("ɔ")], "ɒ": [.phoneme("ɑ")],
        "əl": [.phoneme("ə"), .phoneme("l")], "ən": [.phoneme("ə"), .phoneme("n")],
        "əm": [.phoneme("ə"), .phoneme("m")], "ɑːr": [.phoneme("ɑ"), .phoneme("ɹ")],
        "ɔːr": [.phoneme("ɔ"), .phoneme("ɹ")], "ɒr": [.phoneme("ɔ"), .phoneme("ɹ")],
        "ær": [.phoneme("ɛ"), .phoneme("ɹ")], "ɛr": [.phoneme("ɛ"), .phoneme("ɹ")],
        "ɛər": [.phoneme("ɛ"), .phoneme("ɹ")], "ɪr": [.phoneme("ɪ"), .phoneme("ɹ")],
        "ɪər": [.phoneme("ɪ"), .phoneme("ɹ")], "ʊr": [.phoneme("ʊ"), .phoneme("ɹ")],
        "ʊər": [.phoneme("ʊ"), .phoneme("ɹ")],
        "ɛəˈr": [.phoneme("ɛ"), .stress(.primary), .phoneme("ɹ")],
        "ɛəˌr": [.phoneme("ɛ"), .stress(.secondary), .phoneme("ɹ")],
        "ɪəˈr": [.phoneme("ɪ"), .stress(.primary), .phoneme("ɹ")],
        "ɪəˌr": [.phoneme("ɪ"), .stress(.secondary), .phoneme("ɹ")],
        "ʊəˈr": [.phoneme("ʊ"), .stress(.primary), .phoneme("ɹ")],
        "ʊəˌr": [.phoneme("ʊ"), .stress(.secondary), .phoneme("ɹ")],
        "ɜːr": [.phoneme("ɝ")], "ʌr": [.phoneme("ɝ")], "ɜː": [.phoneme("ɝ")],
        "ər": [.phoneme("ɚ")], "aɪər": [.phoneme("aɪ"), .phoneme("ɚ")],
        "aʊər": [.phoneme("aʊ"), .phoneme("ɚ")], "ɔɪər": [.phoneme("ɔɪ"), .phoneme("ɚ")],
        "juː": [.phoneme("j"), .phoneme("u")],
        "jʊər": [.phoneme("j"), .phoneme("ʊ"), .phoneme("ɹ")],
        "ɒ̃": [.phoneme("ɑ"), .phoneme("n")], "æ̃": [.phoneme("æ"), .phoneme("n")],
    ]

    /// The readings that a `local` pronunciation keeps apart, which the key writes apart from ɛr
    /// and ɜːr (D-163).
    private static let localReadings: [String: [IPAToken]] = [
        "ær": [.phoneme("æ"), .phoneme("ɹ")], "ʌr": [.phoneme("ʌ"), .phoneme("ɹ")],
    ]

    /// Splits a template's parameters into its variants at `,_` (D-161).
    ///
    /// - Parameter parameters: The positional parameters after any labels.
    /// - Returns: The parameters of each variant, in order, each trimmed, empty ones dropped.
    public static func variants(of parameters: [String]) -> [[String]] {
        var variants: [[String]] = [[]]
        for parameter in parameters {
            let symbol = parameter.trimmingCharacters(in: .whitespacesAndNewlines)
            if symbol == variantSeparator {
                variants.append([])
            } else if !symbol.isEmpty {
                variants[variants.count - 1].append(symbol)
            }
        }
        return variants
    }

    /// Reads one variant.
    ///
    /// - Parameters:
    ///   - parameters: The variant's parameters, one symbol each.
    ///   - form: Whether the rows that merge sounds apply; a `local` pronunciation keeps the
    ///     vowel before ɹ and reads ær and ʌr apart (REQ-IPA-10, D-163).
    ///   - spelling: The spelling pronounced, for the words in which ɒr is ɑɹ; empty when not
    ///     known yet.
    /// - Returns: From one to P-CONV-1 distinct pronunciations, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.partialPronunciation` for a partial variant,
    ///   `.unreadableSymbol` for a parameter that is not Wikipedia's code,
    ///   `.malformedOptionalPart` or `.tooManyReadings` for its optional parts, and the first
    ///   reading's error when no reading is valid.
    public static func readings(
        of parameters: [String], form: IPAForm = .generalAmerican, spelling: String = ""
    ) throws(NotationError) -> [AmericanIPA] {
        var symbols: [String] = []
        for parameter in parameters {
            let text = parameter.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                continue
            }
            guard let symbol = WikipediaSymbols.canonical[text] else {
                throw .unreadableSymbol(text)
            }
            symbols.append(symbol)
        }
        // D-161: a variant with a partial mark anywhere is partial.
        if symbols.contains(where: partialMarks.contains) {
            throw .partialPronunciation
        }
        let isLotBeforeRWord = lotBeforeRWords.contains(SpellingKeys.searchKey(spelling))
        var results: [AmericanIPA] = []
        var firstError: NotationError?
        for reading in try expand(symbols) {
            do throws(IPAError) {
                let words = tokens(of: reading, form: form, isLotBeforeRWord: isLotBeforeRWord)
                let ipa = try AmericanIPA(tokens: words, form: form)
                if !results.contains(ipa) {
                    results.append(ipa)
                }
            } catch {
                firstError = firstError ?? .invalid(error)
            }
        }
        // P-CONV-1 counts the distinct readings (D-161).
        guard results.count <= KitConstants.mostReadings else {
            throw .tooManyReadings(results.count)
        }
        if results.isEmpty {
            throw firstError ?? .invalid(.empty)
        }
        return results
    }

    /// Expands the optional parts into every reading, with before without, the leftmost part
    /// changing slowest.
    ///
    /// - Parameter symbols: The variant's symbols.
    /// - Returns: Each reading's symbols.
    /// - Throws: `NotationError.malformedOptionalPart` for a nested, empty, or unclosed part, and
    ///   `.tooManyReadings` when the parts alone would give more than P-CONV-1 readings.
    private static func expand(_ symbols: [String]) throws(NotationError) -> [[String]] {
        let pieces = try self.pieces(of: symbols)
        let optionalCount = pieces.filter(\.isOptional).count
        let readingCount = 1 << min(optionalCount, Int.bitWidth - shiftMargin)
        guard readingCount <= 1 << KitConstants.mostReadings else {
            throw .tooManyReadings(readingCount)
        }
        return (0..<readingCount).map { reading in
            var optionalIndex = 0
            var result: [String] = []
            for piece in pieces {
                guard piece.isOptional else {
                    result += piece.symbols
                    continue
                }
                if reading & (1 << (optionalCount - 1 - optionalIndex)) == 0 {
                    result += piece.symbols
                }
                optionalIndex += 1
            }
            return result
        }
    }

    /// Splits a variant's symbols at its optional parts.
    ///
    /// - Parameter symbols: The variant's symbols.
    /// - Returns: The pieces in order, each marked optional or not.
    /// - Throws: `NotationError.malformedOptionalPart` for a nested, empty, or unclosed part.
    private static func pieces(of symbols: [String]) throws(NotationError)
        -> [(symbols: [String], isOptional: Bool)]
    {
        var pieces: [(symbols: [String], isOptional: Bool)] = []
        var current: [String] = []
        var isInPart = false
        for symbol in symbols {
            switch symbol {
            case openPart:
                guard !isInPart else {
                    throw .malformedOptionalPart
                }
                pieces.append((current, false))
                current = []
                isInPart = true

            case closePart:
                guard isInPart, !current.isEmpty else {
                    throw .malformedOptionalPart
                }
                pieces.append((current, true))
                current = []
                isInPart = false

            default:
                current.append(symbol)
            }
        }
        guard !isInPart else {
            throw .malformedOptionalPart
        }
        pieces.append((current, false))
        return pieces
    }

    /// Turns one reading's symbols into the tokens of each word.
    ///
    /// - Parameters:
    ///   - symbols: The reading's symbols, all Wikipedia's code.
    ///   - form: The form, which decides how ær and ʌr read (D-163).
    ///   - isLotBeforeRWord: Whether ɒr is ɑɹ, in *borrow* and its kin.
    /// - Returns: The tokens of each word.
    private static func tokens(of symbols: [String], form: IPAForm, isLotBeforeRWord: Bool)
        -> [[IPAToken]]
    {
        var words: [[IPAToken]] = [[]]
        for symbol in symbols {
            if wordSpaces.contains(symbol) {
                words.append([])
            } else if let stress = stressMarks[symbol] {
                words[words.count - 1].append(.stress(stress))
            } else if !silent.contains(symbol) {
                words[words.count - 1] += tokens(
                    for: symbol, form: form, isLotBeforeRWord: isLotBeforeRWord)
            }
        }
        return words.filter { !$0.isEmpty }
    }

    /// The American tokens of one symbol (`03` §3.4).
    ///
    /// - Parameters:
    ///   - symbol: The symbol.
    ///   - form: The form, which decides how ær and ʌr read (D-163).
    ///   - isLotBeforeRWord: Whether ɒr is ɑɹ.
    /// - Returns: Its tokens; the symbol itself when it is an American phoneme.
    private static func tokens(for symbol: String, form: IPAForm, isLotBeforeRWord: Bool)
        -> [IPAToken]
    {
        if form == .keepingVowelsBeforeR, let local = localReadings[symbol] {
            return local
        }
        if symbol == "ɒr", isLotBeforeRWord {
            return [.phoneme("ɑ"), .phoneme("ɹ")]
        }
        return readings[symbol] ?? [.phoneme(symbol)]
    }
}
