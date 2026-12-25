/// A Roman numeral after a name, which is its rank: the *II* of *Ludwig II* is "the Second"
/// (REQ-WF-9, D-491).
public struct NameNumeral: Sendable, Hashable {
    /// The numerals P-WF-5 gives a rank, by their letters, from I.
    private static let numbers: [String: Int] = {
        let ones = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
        let written = ["", "X", "XX"].flatMap { ten in ones.map { ten + $0 } }.dropFirst()
        return Dictionary(
            uniqueKeysWithValues: zip(written, KitConstants.ordinals.indices).map { ($0, $1) })
    }()

    /// The words before which a single letter is a numeral though the name goes on: *Charles V of
    /// France*.
    private static let wordsAfterRank: Set<String> = ["of", "the"]

    /// The place of its rank in P-WF-5.
    private let place: Int

    /// The rank as a card writes it, "the Second".
    public var text: String { "the " + KitConstants.ordinals[place].word }

    /// The rank as it is said.
    internal var sound: String { KitConstants.ordinals[place].sound }

    /// Reads a word of a name; nil for the first word and for any word that is no numeral.
    ///
    /// The caller checks that the word before it is a name.
    ///
    /// The single letters I, V, and X are numerals only where the name ends, at a comma, or before
    /// *of* or *the*. *Malcolm X* and the other names of P-WF-5 keep their letter.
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
    }
}
