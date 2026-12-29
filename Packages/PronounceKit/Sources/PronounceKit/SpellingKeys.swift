import Foundation

/// Folds a spelling into the keys that search and the merge compare (`03` §1).
///
/// Every step reads Unicode scalars, not whole characters, so that a letter is folded whatever
/// mark or invisible character stands beside it. A scalar is looked up in the tables of `00` as
/// a character, so that one Unicode holds equal to a listed character counts as that character
/// (the Greek varia is the grave accent).
public enum SpellingKeys {
    /// The apostrophe a merge key writes for every apostrophe of P-KEY-2 (REQ-KEY-4, D-72).
    private static let plainApostrophe: Unicode.Scalar = "'"

    /// The space a merge key writes for every run of spaces and hyphens (REQ-KEY-4).
    private static let space: Unicode.Scalar = " "

    /// The hyphen a merge key writes for a run that starts or ends the spelling and holds a
    /// hyphen (REQ-KEY-4, D-146).
    private static let plainHyphen: Unicode.Scalar = "-"

    /// The comma and the slash, which part the words of a query as spaces and hyphens do
    /// (REQ-KEY-5).
    internal static let wordBreaks: Set<Unicode.Scalar> = [",", "/"]

    /// The search key of a spelling: the loose folding that decides what a query matches.
    ///
    /// It follows REQ-KEY-1. An empty key matches nothing (REQ-KEY-2).
    ///
    /// - Parameter spelling: A spelling or one word of a query.
    /// - Returns: The search key, which may be empty.
    public static func searchKey(_ spelling: String) -> String {
        var key = String.UnicodeScalarView()
        for scalar in firstSteps(spelling) where isKeptInSearchKey(scalar) {
            key.append(scalar)
        }
        return String(key)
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
    /// of spaces and hyphens (P-KEY-5) become one space. A run at either end is removed, except
    /// that one holding a hyphen is written `-`, so *-able* and *able* stay apart (D-146).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The merge key.
    public static func mergeKey(_ spelling: String) -> String {
        var key = String.UnicodeScalarView()
        var inRun = false
        var runHasHyphen = false
        for scalar in firstSteps(plainApostrophes(spelling)) {
            if isSpaceOrHyphen(scalar) {
                inRun = true
                runHasHyphen = runHasHyphen || isHyphen(scalar)
                continue
            }
            if inRun, !key.isEmpty {
                key.append(space)
            } else if inRun, runHasHyphen {
                // A hyphen that starts the spelling stays (D-146).
                key.append(plainHyphen)
            }
            inRun = false
            runHasHyphen = false
            key.append(scalar)
        }
        // A hyphen that ends the spelling, or is all of it, stays (D-146).
        if runHasHyphen {
            key.append(plainHyphen)
        }
        return String(key)
    }

    /// A spelling with every apostrophe of P-KEY-2 written `'`: the merge key's first step
    /// (REQ-KEY-4, D-72).
    ///
    /// Nothing else changes, so the result has as many characters as the spelling.
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The spelling with plain apostrophes.
    public static func plainApostrophes(_ spelling: String) -> String {
        var plain = String.UnicodeScalarView()
        for scalar in spelling.unicodeScalars {
            plain.append(isApostrophe(scalar) ? plainApostrophe : scalar)
        }
        return String(plain)
    }

    /// Whether a character is an apostrophe of P-KEY-2, with or without a mark on it.
    ///
    /// - Parameter character: A character of a spelling.
    /// - Returns: True for each apostrophe that a search key deletes and a merge key writes `'`.
    public static func isApostrophe(_ character: Character) -> Bool {
        character.unicodeScalars.first.map(isApostrophe) ?? false
    }

    /// The merge key of a spelling without the ʻokina, which English leaves out, by which entries
    /// share cards: *Hawaiʻi*, the island, is on the card of *Hawaii* (REQ-UI-9, D-428).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The key.
    public static func cardKey(_ spelling: String) -> String {
        mergeKey(spelling.filter { $0 != KitConstants.okina })
    }

    /// A spelling as someone types it who types no accents, its capitals kept: *Gdańsk* is
    /// Gdansk, *Łódź* is Lodz, and *Hawaiʻi* is Hawaii (REQ-FLOW-4, D-460).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The spelling after steps 1 to 3 of REQ-KEY-1, without the ʻokina.
    public static func withoutAccents(_ spelling: String) -> String {
        unmarked(spelling.filter { $0 != KitConstants.okina })
    }

    /// A spelling in Unicode's canonical composition: *Ro* with a combining diaeresis and *mler*
    /// is *Römler* (R8-32).
    ///
    /// The pipeline writes the spelling of a name that way, so that the answer to it, written in
    /// the usual form, is taken for the same name. The search key is the same for both.
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The spelling with each letter and the marks on it composed where Unicode does.
    public static func composed(_ spelling: String) -> String {
        spelling.precomposedStringWithCanonicalMapping
    }

    /// A text without the characters at its end that a search key ignores, such as a period or a
    /// question mark, so that they do not hide its ending (REQ-KEY-1, R3-12, R6-32).
    ///
    /// An apostrophe stays, as a possessive's: *boys'?* gives *boys'*.
    ///
    /// - Parameter text: The text.
    /// - Returns: The text up to its last character that the search key keeps, or its last
    ///   apostrophe if that comes later.
    public static func withoutIgnoredEnd(_ text: String) -> String {
        let ignored = text.reversed().prefix { character in
            !isApostrophe(character) && searchKey(String(character)).isEmpty
        }
        return String(text.dropLast(ignored.count))
    }

    /// Whether a text ends in an apostrophe and an s, apart from the signs after them that a
    /// search key ignores, as a typed possessive does (REQ-FLOW-9).
    ///
    /// - Parameter text: The text.
    /// - Returns: True for *elmo's*, *ELMO'S*, and *elmo's?*.
    public static func endsInPossessive(_ text: String) -> Bool {
        let bare = withoutIgnoredEnd(text)
        guard let last = bare.last, last == "s" || last == "S", let mark = bare.dropLast().last
        else {
            return false
        }
        return isApostrophe(mark)
    }

    /// Whether a character is a hyphen or dash of P-KEY-5 (D-73): the hyphen-minus, the Unicode
    /// hyphens and dashes, and the minus sign.
    ///
    /// The pipeline splits names at them (REQ-IMP-4, D-195), so that its parts of names and the
    /// merge keys split alike (REQ-ARCH-6, D-276).
    ///
    /// - Parameter character: A character of a spelling.
    /// - Returns: True for each hyphen of P-KEY-5.
    public static func isHyphen(_ character: Character) -> Bool {
        KitConstants.hyphens.contains(character)
    }

    /// Whether a character is the period of P-KEY-2, with or without a mark on it.
    ///
    /// - Parameter character: A character of a spelling.
    /// - Returns: True for the period that a search key deletes.
    public static func isPeriod(_ character: Character) -> Bool {
        character.unicodeScalars.first.map(isPeriod) ?? false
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

    /// A query's words as typed, split as `tokens` splits them, without those whose key is empty
    /// (REQ-KEY-5): what the lookup corrects or composes word by word (REQ-FLOW-5, REQ-WF-5).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The words, unfolded, one for each token.
    public static func typedWords(_ query: String) -> [String] {
        words(query).filter { !searchKey($0).isEmpty }
    }

    /// Whether a query is one word for the word-form rules: it has words, and only hyphens
    /// (P-KEY-5) join them, so *mother-in-law's* is one word, but *Ed Peabody* and *blorf, druck*
    /// are not (REQ-WF-1, REQ-WF-4, REQ-WF-5, D-301).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: True when no space, comma, or slash parts two of its words.
    public static func isOneWordForWordForms(_ query: String) -> Bool {
        wordFormWords(query).count == 1
    }

    /// A query's words for the word-form rules: split at spaces, commas, and slashes, but not at
    /// hyphens, so a hyphen-joined word stays whole, as *mother-in-law* in *Bill mother-in-law*
    /// (REQ-WF-5, D-301).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The words as typed, in order, each with a search key that is not empty.
    public static func wordFormWords(_ query: String) -> [String] {
        // D-301: words joined only by hyphens count as one.
        let parts = query.unicodeScalars.split { scalar in
            !isHyphen(scalar) && (isSpaceOrHyphen(scalar) || wordBreaks.contains(scalar))
        }
        return parts.map { String($0) }.filter { !searchKey($0).isEmpty }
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
    /// Step 1 of the lookup puts the entries spelled as typed first (REQ-FLOW-4, D-127).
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
        text.unicodeScalars.split { isSpaceOrHyphen($0) || wordBreaks.contains($0) }
            .map { String($0) }
    }

    /// Steps 1 to 4 of REQ-KEY-1: NFKD, the letters of P-KEY-1 in either case, no combining
    /// marks, and lower case.
    ///
    /// - Parameter spelling: The text to fold.
    /// - Returns: The folded text's scalars.
    private static func firstSteps(_ spelling: String) -> String.UnicodeScalarView {
        unmarked(spelling).lowercased().unicodeScalars
    }

    /// Steps 1 to 3 of REQ-KEY-1, which keep a text's capitals.
    ///
    /// A letter of P-KEY-1 is replaced before its marks are removed, so *ǿ* folds as *ø* does.
    ///
    /// - Parameter spelling: The text to fold.
    /// - Returns: The text without combining marks or letters of P-KEY-1.
    private static func unmarked(_ spelling: String) -> String {
        var folded = String.UnicodeScalarView()
        for scalar in spelling.decomposedStringWithCompatibilityMapping.unicodeScalars {
            let small = smallLetter(scalar)
            if let letters = KitConstants.foldedLetters[Character(small)] {
                let cased = small == scalar ? letters : letters.capitalized
                folded.append(contentsOf: cased.unicodeScalars)
            } else if !isCombiningMark(scalar) {
                folded.append(scalar)
            }
        }
        return String(folded)
    }

    /// Whether steps 5 and 6 of REQ-KEY-1 keep a scalar: not an apostrophe or a period of
    /// P-KEY-2, and a letter or a decimal digit.
    ///
    /// - Parameter scalar: A scalar after steps 1 to 4.
    /// - Returns: True when the scalar stays in the search key.
    private static func isKeptInSearchKey(_ scalar: Unicode.Scalar) -> Bool {
        guard !isApostrophe(scalar), !isPeriod(scalar) else {
            return false
        }
        return scalar.properties.isAlphabetic || scalar.properties.numericType == .decimal
    }

    /// Whether a scalar is a combining mark, which step 3 of REQ-KEY-1 removes.
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: True for a nonspacing, spacing, or enclosing mark.
    private static func isCombiningMark(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark:
            true

        default:
            false
        }
    }

    /// The small form of a letter, so that a table of small letters matches either case (D-72).
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: The scalar in lower case: the first scalar of its lower-case form.
    private static func smallLetter(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
        scalar.properties.lowercaseMapping.unicodeScalars.first ?? scalar
    }

    /// The small form of a whole character, for the letters of P-KEY-3 (D-72).
    ///
    /// - Parameter character: A character.
    /// - Returns: The character in lower case, or the character itself when lower case is not a
    ///   single character.
    private static func smallLetter(_ character: Character) -> Character {
        let lower = character.lowercased()
        return lower.count == 1 ? Character(lower) : character
    }

    /// Whether a scalar is a space or a hyphen of P-KEY-5 (D-73).
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: True for every Unicode space and for each hyphen of P-KEY-5.
    internal static func isSpaceOrHyphen(_ scalar: Unicode.Scalar) -> Bool {
        KitConstants.hyphens.contains(Character(scalar)) || scalar.properties.isWhitespace
    }

    /// Whether a scalar is a hyphen of P-KEY-5.
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: True for each hyphen of P-KEY-5.
    private static func isHyphen(_ scalar: Unicode.Scalar) -> Bool {
        KitConstants.hyphens.contains(Character(scalar))
    }

    /// Whether a scalar is an apostrophe of P-KEY-2.
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: True for each apostrophe of P-KEY-2.
    private static func isApostrophe(_ scalar: Unicode.Scalar) -> Bool {
        KitConstants.apostrophes.contains(Character(scalar))
    }

    /// Whether a scalar is the period of P-KEY-2.
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: True for the period.
    private static func isPeriod(_ scalar: Unicode.Scalar) -> Bool {
        Character(scalar) == KitConstants.period
    }
}
