import Foundation

/// Reads General IPA, as Wiktionary, Wikipedia's `{{IPA|en|…}}`, and model answers write it, into
/// American English IPA (REQ-CONV-1).
public enum GeneralIPAReader {
    /// The pairs of delimiters that may stand around the string.
    private static let delimiters: [Unicode.Scalar: Unicode.Scalar] = ["/": "/", "[": "]"]

    /// The parenthesis that opens an optional part.
    private static let openPart: Unicode.Scalar = "("

    /// The parenthesis that closes an optional part.
    private static let closePart: Unicode.Scalar = ")"

    /// The schwa that, optional before n, l, or m, is read as always there (D-199).
    private static let schwa: Unicode.Scalar = "ə"

    /// The consonants before which an optional schwa is read as always there: *Russian*
    /// /ˈɹʌʃ(ə)n/ is ˈɹʌʃən only (D-199).
    private static let consonantsAfterSchwa: Set<Unicode.Scalar> = ["n", "l", "m"]

    /// The space that is trimmed from either end.
    private static let space: Unicode.Scalar = " "

    /// The mark that joins two transcriptions of one word (D-143).
    private static let alternativeMark: Unicode.Scalar = "~"

    /// The letters an optional (ɹ) or (r) is read as ɹ after (D-141): the vowel letters the
    /// table reads, and those it rewrites into one.
    private static let vowelLetters: Set<Unicode.Scalar> = [
        "i", "ɪ", "e", "ɛ", "æ", "ɑ", "ɔ", "o", "ʊ", "u", "ʌ", "ə", "a", "ɝ", "ɚ", "ɜ", "ɒ", "ᵻ",
        "ɨ", "ᵿ",
    ]

    /// The marks that may stand between a vowel and an optional (ɹ) after it (D-141): the length
    /// mark and the non-syllabic mark.
    private static let marksAfterVowel: Set<Unicode.Scalar> = ["\u{02D0}", "\u{032F}"]

    /// The letters that an optional part after a vowel reads as ɹ for (D-141).
    private static let optionalRhotics: Set<Unicode.Scalar> = ["ɹ", "r"]

    /// The ɹ that an optional (ɹ) or (r) after a vowel is read as (D-141).
    private static let rhotic: Unicode.Scalar = "ɹ"

    /// How many scalars an optional (ɹ) or (r) is, its parentheses included.
    private static let optionalRhoticLength = 3

    /// The most optional parts one transcription may hold, whatever readings they give.
    ///
    /// P-CONV-1 counts distinct readings (D-153), which can be far fewer than the readings the
    /// parts give; this bound keeps the work small for any input (R1-15). It is no value of the
    /// spec: six parts give 64 readings.
    private static let mostOptionalParts = 6

    /// Reads a string, such as `/dɪˈluː.luː/`, into each of its readings.
    ///
    /// An optional part `(x)` gives two readings, with and without x, except that `(ɹ)` or `(r)`
    /// after a vowel is ɹ (D-141) and `(ə)` before n, l, or m is ə (D-199). Readings come with
    /// before without, the leftmost part changing slowest, and readings that normalize alike are
    /// given once. Two transcriptions joined by `~` are each read, the first first (D-143). A
    /// reading that cannot be read is left out when another one can be (D-153).
    ///
    /// - Parameters:
    ///   - text: The string.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (REQ-IPA-10).
    /// - Returns: From one to P-CONV-1 distinct pronunciations for each transcription,
    ///   normalized (REQ-IPA-8).
    /// - Throws: `NotationError` when a transcription is malformed or gives more than P-CONV-1
    ///   distinct readings, or the first reading's error when no reading can be read.
    public static func readings(of text: String, form: IPAForm = .generalAmerican)
        throws(NotationError) -> [AmericanIPA]
    {
        let scalars = Array(text.decomposedStringWithCanonicalMapping.unicodeScalars)
        var results: [AmericanIPA] = []
        var firstError: NotationError?
        // Two transcriptions joined by ~ are read as two strings (D-143).
        let transcriptions = scalars.split(
            separator: alternativeMark, omittingEmptySubsequences: false)
        for transcription in transcriptions {
            for outcome in try outcomes(of: Array(transcription), form: form) {
                switch outcome {
                case .success(let ipa):
                    if !results.contains(ipa) {
                        results.append(ipa)
                    }

                case .failure(let error):
                    firstError = firstError ?? error
                }
            }
        }
        if results.isEmpty, let firstError {
            throw firstError
        }
        return results
    }

    /// Reads one transcription into the outcome of each of its readings.
    ///
    /// - Parameters:
    ///   - scalars: The transcription, perhaps with spaces at either end.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (REQ-IPA-10).
    /// - Returns: Each reading's pronunciation or error, in order.
    /// - Throws: `NotationError` for unmatched delimiters, a malformed optional part, or more
    ///   readings than P-CONV-1 allows.
    private static func outcomes(of scalars: [Unicode.Scalar], form: IPAForm)
        throws(NotationError) -> [Result<AmericanIPA, NotationError>]
    {
        var trimmed = scalars[...]
        while trimmed.first == space {
            trimmed.removeFirst()
        }
        while trimmed.last == space {
            trimmed.removeLast()
        }
        let inside = withRhoticsAfterVowels(try withoutDelimiters(Array(trimmed)))
        var outcomes: [Result<AmericanIPA, NotationError>] = []
        var distinct: Set<AmericanIPA> = []
        for reading in try expand(inside) {
            let outcome = Self.outcome(of: reading, form: form)
            if case .success(let ipa) = outcome {
                distinct.insert(ipa)
            }
            outcomes.append(outcome)
        }
        // P-CONV-1 counts the distinct readings (D-85, D-153).
        guard distinct.count <= KitConstants.mostReadings else {
            throw .tooManyReadings(distinct.count)
        }
        return outcomes
    }

    /// Reads one reading, without optional parts.
    ///
    /// - Parameters:
    ///   - reading: The reading.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (REQ-IPA-10).
    /// - Returns: The pronunciation, or why the reading cannot be read.
    private static func outcome(of reading: [Unicode.Scalar], form: IPAForm)
        -> Result<AmericanIPA, NotationError>
    {
        do throws(NotationError) {
            let words = try GeneralIPATokenizer.words(of: reading)
            do {
                return .success(try AmericanIPA(tokens: words, form: form))
            } catch {
                return .failure(.invalid(error))
            }
        } catch {
            return .failure(error)
        }
    }

    /// Removes the slashes or brackets around a string.
    ///
    /// - Parameter scalars: The string.
    /// - Returns: The string inside its delimiters, or the string itself when it has none.
    /// - Throws: `NotationError.unmatchedDelimiter` when one end has a delimiter and the other
    ///   does not have its partner.
    private static func withoutDelimiters(_ scalars: [Unicode.Scalar]) throws(NotationError)
        -> [Unicode.Scalar]
    {
        guard let first = scalars.first, let last = scalars.last else {
            return scalars
        }
        if let partner = delimiters[first] {
            guard scalars.count > 1, last == partner else {
                throw .unmatchedDelimiter
            }
            return Array(scalars.dropFirst().dropLast())
        }
        guard !delimiters.values.contains(last) else {
            throw .unmatchedDelimiter
        }
        return scalars
    }

    /// Reads an optional `(ɹ)` or `(r)` directly after a vowel as ɹ: the r that a transcription
    /// for both rhotic and non-rhotic accents marks as optional (D-141).
    ///
    /// The vowel may carry a length mark or a non-syllabic mark. After anything else, such as a
    /// consonant, the part stays optional.
    ///
    /// - Parameter scalars: The string, without delimiters.
    /// - Returns: The string with those parts written as ɹ.
    private static func withRhoticsAfterVowels(_ scalars: [Unicode.Scalar]) -> [Unicode.Scalar] {
        var result: [Unicode.Scalar] = []
        var index = 0
        while index < scalars.count {
            let part = Array(scalars[index...].prefix(optionalRhoticLength))
            let isPart =
                part.count == optionalRhoticLength && part.first == openPart
                && part.last == closePart && optionalRhotics.contains(part[1])
            if isPart, endsWithVowel(result) {
                result.append(rhotic)
                index += optionalRhoticLength
            } else {
                result.append(scalars[index])
                index += 1
            }
        }
        return result
    }

    /// Whether text ends with a vowel letter, perhaps followed by a length or non-syllabic mark.
    ///
    /// - Parameter scalars: The text so far.
    /// - Returns: True when its last letter is a vowel and nothing else follows it but marks.
    private static func endsWithVowel(_ scalars: [Unicode.Scalar]) -> Bool {
        guard let last = scalars.last(where: { !marksAfterVowel.contains($0) }) else {
            return false
        }
        return vowelLetters.contains(last)
    }

    /// Expands the optional parts into every reading (P-CONV-1, D-85).
    ///
    /// - Parameter scalars: The string, with its optional parts in parentheses.
    /// - Returns: Each reading, with before without, the leftmost part changing slowest.
    /// - Throws: `NotationError.malformedOptionalPart` for a nested, empty, or unclosed part, and
    ///   `NotationError.tooManyReadings` for more parts than the work allows (R1-15).
    private static func expand(_ scalars: [Unicode.Scalar]) throws(NotationError)
        -> [[Unicode.Scalar]]
    {
        let pieces = try Self.pieces(of: scalars)
        let optionalCount = pieces.filter(\.isOptional).count
        guard optionalCount <= mostOptionalParts else {
            // Shifting past the width of `Int` gives 0 or a negative number: count `Int.max`
            // readings instead (R1-15).
            throw .tooManyReadings(optionalCount < Int.bitWidth - 1 ? 1 << optionalCount : .max)
        }
        return (0..<(1 << optionalCount)).map { reading in
            var optionalIndex = 0
            var result: [Unicode.Scalar] = []
            for piece in pieces {
                guard piece.isOptional else {
                    result += piece.scalars
                    continue
                }
                let bit = optionalCount - 1 - optionalIndex
                if reading & (1 << bit) == 0 {
                    result += piece.scalars
                }
                optionalIndex += 1
            }
            return result
        }
    }

    /// Splits a string into its fixed and optional pieces.
    ///
    /// - Parameter scalars: The string.
    /// - Returns: The pieces in order.
    /// - Throws: `NotationError.malformedOptionalPart` for a nested, empty, or unclosed part.
    private static func pieces(of scalars: [Unicode.Scalar]) throws(NotationError)
        -> [GeneralIPAPiece]
    {
        var pieces: [GeneralIPAPiece] = []
        var current: [Unicode.Scalar] = []
        var isInPart = false
        for (index, scalar) in scalars.enumerated() {
            switch scalar {
            case openPart:
                guard !isInPart else {
                    throw .malformedOptionalPart
                }
                pieces.append(GeneralIPAPiece(scalars: current, isOptional: false))
                current = []
                isInPart = true

            case closePart:
                guard isInPart, !current.isEmpty else {
                    throw .malformedOptionalPart
                }
                // D-199: (ə) before n, l, or m is the syllable, and is no optional part.
                let next = scalars.dropFirst(index + 1).first
                let isSyllable =
                    current == [schwa] && next.map(consonantsAfterSchwa.contains) == true
                pieces.append(GeneralIPAPiece(scalars: current, isOptional: !isSyllable))
                current = []
                isInPart = false

            default:
                current.append(scalar)
            }
        }
        guard !isInPart else {
            throw .malformedOptionalPart
        }
        pieces.append(GeneralIPAPiece(scalars: current, isOptional: false))
        return pieces
    }
}
