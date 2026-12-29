/// A Roman numeral among the words of a query: a rank after a name, the *II* of *Ludwig II* "the
/// Second", and a number after any other word, that of *phase II* "two" (REQ-WF-9, D-491, D-511).
public struct NameNumeral: Sendable, Hashable {
    /// The numerals P-WF-5 gives a rank and a number, by their letters, from I.
    private static let numbers: [String: Int] = {
        let ones = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
        let written = ["", "X", "XX"].flatMap { ten in ones.map { ten + $0 } }.dropFirst()
        return Dictionary(
            uniqueKeysWithValues: zip(written, KitConstants.ordinals.indices).map { ($0, $1) })
    }()

    /// The words before which a single letter is a numeral though the name goes on: *Charles V of
    /// France*.
    private static let wordsAfterRank: Set<String> = ["of", "the"]

    /// The place of what it says in P-WF-5.
    private let place: Int

    /// Whether it is a rank and not a number.
    public let isRank: Bool

    /// What it says as a card writes it: "the Second", or "two".
    public var text: String {
        isRank ? "the " + KitConstants.ordinals[place].word : KitConstants.cardinals[place].word
    }

    /// What it says, as it is said.
    internal var sound: String {
        (isRank ? KitConstants.ordinals : KitConstants.cardinals)[place].sound
    }

    /// Reads a word after a name as its rank; nil for the first word and for any word that is no
    /// numeral.
    ///
    /// The caller checks that the word before it is a name.
    ///
    /// The single letters I, V, and X are numerals only where the name ends, at a comma, or before
    /// *of* or *the*. *Malcolm X* and the other names of P-WF-5 keep their letters.
    ///
    /// - Parameters:
    ///   - index: The word's place among the words of the name.
    ///   - words: The words.
    public init?(at index: Int, of words: [NameWord]) {
        let word = words[index]
        guard index > 0, let rank = Self.numbers[word.text.uppercased()],
            !KitConstants.namesWithLetters.contains(
                SpellingKeys.searchKey(words.map(\.text).joined()))
        else {
            return nil
        }
        if word.text.count == 1, !word.isBeforeBreak, index + 1 < words.count,
            !Self.wordsAfterRank.contains(SpellingKeys.searchKey(words[index + 1].text))
        {
            return nil
        }
        self.place = rank
        self.isRank = true
    }

    /// Reads a word after any other word as its number: *phase ii*, *type II diabetes* (D-511).
    ///
    /// Nil for the first word, for a single letter (*vitamin C*, *gen X*), and after a little word,
    /// where *IV* is the drip and *vi* the editor.
    ///
    /// - Parameters:
    ///   - index: The word's place among the words of the query.
    ///   - words: The words.
    public init?(numberAt index: Int, of words: [NameWord]) {
        let word = words[index].text
        guard index > 0, word.count > 1, let number = Self.numbers[word.uppercased()],
            !KitConstants.littleWords.contains(SpellingKeys.searchKey(words[index - 1].text)),
            !KitConstants.namesWithLetters.contains(
                SpellingKeys.searchKey(words.map(\.text).joined()))
        else {
            return nil
        }
        self.place = number
        self.isRank = false
    }

    /// Whether a word is a numeral of P-WF-5, as typed or not: *ii*, *XXI*, and *x*.
    ///
    /// - Parameter word: The word.
    /// - Returns: True when it is.
    public static func isNumeral(_ word: String) -> Bool { numbers[word.uppercased()] != nil }

    /// Whether a word is typed as a name is written, with one capital: the *Xi* of *David Xi* may
    /// be a surname, that of *Louis XI* or *louis xi* may not (D-511).
    ///
    /// - Parameter word: The word.
    /// - Returns: True for *Xi* and *Vi*.
    public static func isWrittenAsName(_ word: String) -> Bool {
        word.count > 1 && word.first?.isUppercase == true
            && word.dropFirst().allSatisfy(\.isLowercase)
    }

    /// Whether a word is one of P-WF-6: a name of popes and kings that is an everyday word first.
    ///
    /// - Parameter word: The word.
    /// - Returns: True for *Urban*.
    public static func isRegnalName(_ word: String) -> Bool {
        KitConstants.regnalNames.contains(SpellingKeys.searchKey(word))
    }
}
