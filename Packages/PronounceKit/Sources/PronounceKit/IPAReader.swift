/// Reads an American English IPA string into the tokens of each word (REQ-IPA-2, REQ-IPA-3).
internal enum IPAReader {
    /// Splits a string into words and reads each word's phonemes and stress marks.
    ///
    /// Two-letter phonemes are read greedily (REQ-IPA-3), a dot only keeps two phonemes apart
    /// (REQ-IPA-4), and extra spaces are dropped (D-79), as is a lone dot (D-152).
    ///
    /// - Parameter text: The string.
    /// - Returns: The tokens of each word, in order.
    /// - Throws: `IPAError.empty` for a string with no word, and `IPAError.unknownSymbol` for a
    ///   character outside the symbol set.
    internal static func words(of text: String) throws(IPAError) -> [[IPAToken]] {
        // A word that is only dots is a lone dot, dropped as D-79 drops a dot (D-152).
        let words = text.split(separator: IPASymbols.space).filter { word in
            word.contains { $0 != IPASymbols.dot }
        }
        guard !words.isEmpty else {
            throw .empty
        }
        var result: [[IPAToken]] = []
        for word in words {
            result.append(try tokens(of: Array(word)))
        }
        return result
    }

    /// Reads one word.
    ///
    /// - Parameter characters: The word's characters.
    /// - Returns: Its tokens.
    /// - Throws: `IPAError.unknownSymbol` for a character outside the symbol set.
    private static func tokens(of characters: [Character]) throws(IPAError) -> [IPAToken] {
        var tokens: [IPAToken] = []
        var index = 0
        while index < characters.count {
            let character = characters[index]
            index += 1
            switch character {
            case IPASymbols.primaryMark:
                tokens.append(.stress(.primary))

            case IPASymbols.secondaryMark:
                tokens.append(.stress(.secondary))

            case IPASymbols.dot:
                // A dot only keeps the phonemes on either side apart (REQ-IPA-4).
                continue

            default:
                if index < characters.count,
                    IPASymbols.twoLetterPhonemes.contains(String([character, characters[index]]))
                {
                    tokens.append(.phoneme(String([character, characters[index]])))
                    index += 1
                    continue
                }
                let symbol = String(character)
                guard IPASymbols.isVowel(symbol) || IPASymbols.consonants.contains(symbol) else {
                    throw .unknownSymbol(symbol)
                }
                tokens.append(.phoneme(symbol))
            }
        }
        return tokens
    }
}
