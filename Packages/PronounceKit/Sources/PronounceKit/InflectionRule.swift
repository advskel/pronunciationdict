/// One way an ending comes off a word, for `InflectionBase` (REQ-WF-1, D-244).
internal struct InflectionRule: Sendable {
    /// The letters taken off, in small letters; matched ignoring case.
    private let suffix: String

    /// The letters put back in their place, such as the y of "ies".
    private let replacement: String

    /// Whether a typed 's or s' is taken off instead of `suffix`.
    private let possessive: Bool

    /// Whether the stem with a doubled final consonant undone follows the stem itself.
    private let undoublesStem: Bool

    /// The ending taken off.
    internal let ending: InflectionEnding

    /// Makes a rule that takes off a suffix.
    ///
    /// - Parameters:
    ///   - suffix: The letters taken off.
    ///   - replacement: The letters put back.
    ///   - ending: The ending.
    ///   - undoublesStem: Whether a doubled final consonant is also undone.
    internal init(
        suffix: String,
        replacement: String,
        ending: InflectionEnding,
        undoublesStem: Bool
    ) {
        self.suffix = suffix
        self.replacement = replacement
        self.possessive = false
        self.undoublesStem = undoublesStem
        self.ending = ending
    }

    /// Makes the rule that takes off a typed 's or s', with any apostrophe (REQ-KEY-1).
    ///
    /// - Parameter ending: The ending.
    internal init(possessiveOf ending: InflectionEnding) {
        self.suffix = "s"
        self.replacement = ""
        self.possessive = true
        self.undoublesStem = false
        self.ending = ending
    }

    /// A stem with its doubled final consonant undone: two equal final letters that are not a,
    /// e, i, o, or u (REQ-WF-1, D-244).
    ///
    /// - Parameter stem: The stem.
    /// - Returns: The stem with one of them taken off; none when it ends otherwise.
    private static func undoubled(_ stem: [Character]) -> [[Character]] {
        guard let last = stem.last.map({ Character($0.lowercased()) }),
            let before = stem.dropLast().last.map({ Character($0.lowercased()) }),
            last == before, last.isLetter, !KitConstants.vowelLetters.contains(last)
        else {
            return []
        }
        return [Array(stem.dropLast())]
    }

    /// The stems a word gives under this rule, in order; none when it does not end so.
    ///
    /// - Parameter word: The word's characters.
    /// - Returns: The stems.
    internal func stems(of word: [Character]) -> [[Character]] {
        let taken = possessive ? suffix.count + 1 : suffix.count
        guard word.count > taken else {
            return []
        }
        let tail = word.suffix(taken).map { Character($0.lowercased()) }
        if possessive {
            let apostropheFirst = SpellingKeys.isApostrophe(tail[0]) && tail[1] == "s"
            let apostropheLast = tail[0] == "s" && SpellingKeys.isApostrophe(tail[1])
            guard apostropheFirst || apostropheLast else {
                return []
            }
        } else if String(tail) != suffix {
            return []
        }
        let stem = Array(word.dropLast(taken))
        var stems = [stem + Array(replacement)]
        if undoublesStem {
            stems += Self.undoubled(stem)
        }
        return stems
    }
}
