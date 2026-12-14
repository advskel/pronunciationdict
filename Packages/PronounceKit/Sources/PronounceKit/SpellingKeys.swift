import Foundation

/// Folds a spelling into the keys that search and the merge compare (`03` §1).
public enum SpellingKeys {
    /// The search key of a spelling: the loose folding that decides what a query matches.
    ///
    /// It follows REQ-KEY-1. An empty key matches nothing (REQ-KEY-2).
    ///
    /// - Parameter spelling: A spelling or one word of a query.
    /// - Returns: The search key, which may be empty.
    public static func searchKey(_ spelling: String) -> String {
        let folded = firstSteps(spelling).filter { character in
            // Step 5: the apostrophes and periods of P-KEY-2.
            !KitConstants.apostrophes.contains(character) && character != KitConstants.period
        }
        // Step 6: only letters and decimal digits remain.
        return String(folded.filter { $0.isLetter || isDecimalDigit($0) })
    }

    /// The alternate key of a spelling that contains ä, ö, or ü in either case: the search key
    /// of the spelling with P-KEY-3 applied first (REQ-KEY-3, D-72).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The alternate key, or nil when the spelling has none of those letters.
    public static func alternateKey(_ spelling: String) -> String? {
        var found = false
        var replaced = ""
        for character in spelling {
            if let letters = KitConstants.alternateLetters[smallLetter(character)] {
                found = true
                replaced += letters
            } else {
                replaced.append(character)
            }
        }
        return found ? searchKey(replaced) : nil
    }

    /// The merge key of a spelling: the strict folding that decides whether two sources agree.
    ///
    /// It follows REQ-KEY-4. Apostrophes become `'` before the first step (D-72), and runs
    /// of spaces and hyphens (P-KEY-5) become one space.
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The merge key.
    public static func mergeKey(_ spelling: String) -> String {
        let apostrophesWritten = String(
            spelling.map { KitConstants.apostrophes.contains($0) ? "'" : $0 })
        var key = ""
        var inRun = false
        for character in firstSteps(apostrophesWritten) {
            if isSpaceOrHyphen(character) {
                inRun = true
                continue
            }
            if inRun, !key.isEmpty {
                key.append(" ")
            }
            inRun = false
            key.append(character)
        }
        return key
    }

    /// The tokens of a query: the search key of each of its words.
    ///
    /// Words are split at spaces, commas, hyphens, and slashes. A word whose key is empty is
    /// dropped (REQ-KEY-5, D-73).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The search key of each word, in order.
    public static func tokens(_ query: String) -> [String] {
        words(query).map { searchKey($0) }.filter { !$0.isEmpty }
    }

    /// The words the full-text table holds for a spelling or a context: each word's token, then
    /// its alternate key when it has one (REQ-DB-6, D-90).
    ///
    /// Words are split as a query's are (REQ-KEY-5), so a query's tokens match them.
    ///
    /// - Parameter text: A spelling or a context.
    /// - Returns: The folded words, in order.
    public static func fullTextWords(_ text: String) -> [String] {
        words(text).flatMap { word -> [String] in
            let token = searchKey(word)
            guard !token.isEmpty else {
                return []
            }
            guard let alternate = alternateKey(word), alternate != token, !alternate.isEmpty else {
                return [token]
            }
            return [token, alternate]
        }
    }

    /// Whether two spellings are the same apart from capital letters.
    ///
    /// Step 1 of the lookup puts the entries spelled as typed first (REQ-FLOW-4, D-127), and a
    /// word and a name share a card only when their spellings match this way (REQ-UI-9, D-125).
    /// Nothing else is folded: accents, apostrophes, spaces, and hyphens still count.
    ///
    /// - Parameters:
    ///   - lhs: One spelling.
    ///   - rhs: Another spelling.
    /// - Returns: True when they differ at most in case.
    public static func sameIgnoringCase(_ lhs: String, _ rhs: String) -> Bool {
        lhs.lowercased() == rhs.lowercased()
    }

    /// Splits text into words at spaces, commas, hyphens, and slashes (REQ-KEY-5, D-73).
    ///
    /// - Parameter text: A query, a spelling, or a context.
    /// - Returns: The words, unfolded.
    private static func words(_ text: String) -> [String] {
        text.split { isSpaceOrHyphen($0) || $0 == "," || $0 == "/" }.map(String.init)
    }

    /// Steps 1 to 4 of REQ-KEY-1: NFKD, the letters of P-KEY-1 in either case, no combining
    /// marks, and lower case.
    ///
    /// - Parameter spelling: The text to fold.
    /// - Returns: The folded text.
    private static func firstSteps(_ spelling: String) -> String {
        var replaced = ""
        for character in spelling.decomposedStringWithCompatibilityMapping {
            replaced += KitConstants.foldedLetters[smallLetter(character)] ?? String(character)
        }
        let unmarked = replaced.unicodeScalars.filter { scalar in
            switch scalar.properties.generalCategory {
            case .nonspacingMark, .spacingMark, .enclosingMark:
                false

            default:
                true
            }
        }
        return String(String.UnicodeScalarView(unmarked)).lowercased()
    }

    /// The small form of a letter, so that a table of small letters matches either case (D-72).
    ///
    /// - Parameter character: A character.
    /// - Returns: The character in lower case, or the character itself when lower case is not a
    ///   single character.
    private static func smallLetter(_ character: Character) -> Character {
        let lower = character.lowercased()
        return lower.count == 1 ? Character(lower) : character
    }

    /// Whether a character is a space or a hyphen of P-KEY-5 (D-73).
    ///
    /// - Parameter character: A character.
    /// - Returns: True for every Unicode space and for each hyphen of P-KEY-5.
    private static func isSpaceOrHyphen(_ character: Character) -> Bool {
        KitConstants.hyphens.contains(character)
            || character.unicodeScalars.allSatisfy(\.properties.isWhitespace)
    }

    /// Whether a character is a decimal digit, the "digit" of REQ-KEY-1's step 6.
    ///
    /// - Parameter character: A character.
    /// - Returns: True when every scalar of the character is a decimal digit.
    private static func isDecimalDigit(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { $0.properties.numericType == .decimal }
    }
}
