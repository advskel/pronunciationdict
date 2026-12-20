import PronounceKit

/// Chooses the text a search key shows among its entries' texts (REQ-IDX-4, D-226).
internal enum DisplayText {
    /// What a merge key writes for a hyphen that is all of a spelling (REQ-KEY-4, D-146).
    private static let keptHyphen = "-"

    /// Whether one text is a better display text for a key than another: the one spelled
    /// exactly as the key, else the one with fewer capitals not beginning a later word,
    /// apostrophes, hyphens, and periods (D-363), else a `name` entry's text over a possessive
    /// or a clipped word (D-238).
    ///
    /// Texts that still tie keep the order they came in, which is `sort` order, so "in" shows
    /// *in* and not *i'n*, and "up" *up* and not *UP*; "james" shows *James*, not *james'*.
    ///
    /// - Parameters:
    ///   - candidate: A text.
    ///   - current: The text chosen so far.
    ///   - key: The search key.
    ///   - isName: Whether `candidate` is the spelling of a `name` entry.
    /// - Returns: True when `candidate` is to replace `current`.
    internal static func isBetter(
        _ candidate: String, than current: String, key: String, isName: Bool
    ) -> Bool {
        let isKey = (ExactText(candidate) == ExactText(key), ExactText(current) == ExactText(key))
        if isKey.0 != isKey.1 {
            return isKey.0
        }
        let counts = (marks(in: candidate), marks(in: current))
        if counts.0 != counts.1 {
            return counts.0 < counts.1
        }
        // D-238: of texts as plain, a name's comes before a possessive or a clipped word.
        return isName && !isKey.1 && ShortenedSpelling.isPossessiveOrClipped(current)
            && !ShortenedSpelling.isPossessiveOrClipped(candidate)
    }

    /// How many capitals, apostrophes, hyphens, and periods a text has (D-226, D-363).
    ///
    /// A capital that begins the second or a later word, after a space, is not counted (D-363):
    /// "Cherry Hill" and *Cherryhill* both have one. The first letter of a text and a capital
    /// after a hyphen count, so *all-day* and *Allday* tie as before, and *a mite* has none.
    ///
    /// The apostrophes and the period are P-KEY-2's and the hyphens P-KEY-5's, which
    /// `PronounceKit` knows (REQ-PIPE-4): a hyphen is a character whose merge key is a hyphen.
    ///
    /// - Parameter text: A spelling or a context.
    /// - Returns: The count.
    internal static func marks(in text: String) -> Int {
        var count = 0
        var beginsLaterWord = false
        for character in text {
            let isHyphen = SpellingKeys.mergeKey(String(character)) == keptHyphen
            // D-363: the first letter of the text and a capital after a hyphen still count.
            if (character.isUppercase && !beginsLaterWord) || isHyphen
                || SpellingKeys.isApostrophe(character) || SpellingKeys.isPeriod(character)
            {
                count += 1
            }
            beginsLaterWord = character.isWhitespace
        }
        return count
    }
}
