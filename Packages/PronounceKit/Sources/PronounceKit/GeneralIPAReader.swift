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

    /// The space that is trimmed from either end.
    private static let space: Unicode.Scalar = " "

    /// Reads a string, such as `/dɪˈluː.luː/`, into each of its readings.
    ///
    /// An optional part `(x)` gives two readings, with and without x. Readings come with before
    /// without, the leftmost part changing slowest, and readings that normalize alike are given
    /// once.
    ///
    /// - Parameters:
    ///   - text: The string.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (REQ-IPA-10).
    /// - Returns: From one to P-CONV-1 distinct pronunciations, normalized (REQ-IPA-8).
    /// - Throws: `NotationError` when the string, or any of its readings, cannot be read.
    public static func readings(of text: String, form: IPAForm = .generalAmerican)
        throws(NotationError) -> [AmericanIPA]
    {
        var scalars = Array(text.decomposedStringWithCanonicalMapping.unicodeScalars)
        while scalars.first == space {
            scalars.removeFirst()
        }
        while scalars.last == space {
            scalars.removeLast()
        }
        var results: [AmericanIPA] = []
        for reading in try expand(try withoutDelimiters(scalars)) {
            let words = try GeneralIPATokenizer.words(of: reading)
            let ipa: AmericanIPA
            do {
                ipa = try AmericanIPA(tokens: words, form: form)
            } catch {
                throw .invalid(error)
            }
            if !results.contains(ipa) {
                results.append(ipa)
            }
        }
        return results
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

    /// Expands the optional parts into every reading (P-CONV-1, D-85).
    ///
    /// - Parameter scalars: The string, with its optional parts in parentheses.
    /// - Returns: Each reading, with before without, the leftmost part changing slowest.
    /// - Throws: `NotationError.malformedOptionalPart` for a nested, empty, or unclosed part, and
    ///   `NotationError.tooManyReadings` for more readings than P-CONV-1.
    private static func expand(_ scalars: [Unicode.Scalar]) throws(NotationError)
        -> [[Unicode.Scalar]]
    {
        let pieces = try Self.pieces(of: scalars)
        let optionalCount = pieces.filter(\.isOptional).count
        // Shifting past the width of `Int` gives 0 or a negative number, which would pass the
        // check below: count `Int.max` readings instead (R1-15).
        let readingCount = optionalCount < Int.bitWidth - 1 ? 1 << optionalCount : Int.max
        guard readingCount <= KitConstants.mostReadings else {
            throw .tooManyReadings(readingCount)
        }
        return (0..<readingCount).map { reading in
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
        for scalar in scalars {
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
                pieces.append(GeneralIPAPiece(scalars: current, isOptional: true))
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
