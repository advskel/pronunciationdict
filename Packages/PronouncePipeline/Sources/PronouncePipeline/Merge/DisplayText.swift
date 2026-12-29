import PronounceKit

/// Chooses the text a search key shows among its entries' texts (REQ-IDX-4, D-226).
internal struct DisplayText: Sendable {
    /// What a merge key writes for a hyphen that is all of a spelling (REQ-KEY-4, D-146).
    private static let keptHyphen = "-"

    /// The search key.
    internal let key: String

    /// The spelling of the meaning that the review puts first, if it says so (D-457).
    internal var leading: String?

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

    /// The text of a key once an entry is weighed: REQ-IDX-4's text in the form of the meaning that
    /// the review puts first (D-457), else the one spelled as the key, else the plainest one, else
    /// a name's over a possessive; of equals, the first in sort order (D-226, D-238).
    ///
    /// - Parameters:
    ///   - own: The entry's key.
    ///   - entry: The entry.
    ///   - current: The text chosen so far.
    /// - Returns: The text.
    internal func best(for own: EntryKey, of entry: Entry, over current: String) -> String {
        let isName = own.isFromSpelling && entry.kind == .name
        let best = isBetter(own.text, than: current, isName: isName) ? own.text : current
        // D-302: when the context gives the key too, it is weighed as well.
        guard own.isFromSpelling, !entry.context.isEmpty,
            SpellingKeys.searchKey(entry.context) == key,
            isBetter(entry.context, than: best, isName: false)
        else {
            return best
        }
        return entry.context
    }

    /// Whether one text is a better display text than another: the one that is, but for its
    /// capitals, the spelling of the meaning that the review puts first; else the one spelled
    /// exactly as the key; else that very spelling, with its capitals; else the one with fewer
    /// capitals not beginning a later word, apostrophes, hyphens, and periods (D-363); else a
    /// `name` entry's text over a possessive or a clipped word (D-238).
    ///
    /// Texts that still tie keep the order they came in, which is `sort` order, so "in" shows
    /// *in* and not *i'n*, and "up" *up* and not *UP*; "james" shows *James*, not *james'*. The
    /// review puts the name *Newman* first, so "newman" shows it and not *new man*, and the agency
    /// first of "dea", which shows *DEA* and not *Dea*.
    ///
    /// - Parameters:
    ///   - candidate: A text.
    ///   - current: The text chosen so far.
    ///   - isName: Whether `candidate` is the spelling of a `name` entry.
    /// - Returns: True when `candidate` is to replace `current`.
    internal func isBetter(_ candidate: String, than current: String, isName: Bool) -> Bool {
        if let leading {
            let leads = [candidate, current].map { SpellingKeys.sameIgnoringCase($0, leading) }
            if leads[0] != leads[1] {
                return leads[0]
            }
        }
        let isKey = (ExactText(candidate) == ExactText(key), ExactText(current) == ExactText(key))
        if isKey.0 != isKey.1 {
            return isKey.0
        }
        if let leading {
            let isLeading = [candidate, current].map { ExactText($0) == ExactText(leading) }
            if isLeading[0] != isLeading[1] {
                return isLeading[0]
            }
        }
        let counts = (Self.marks(in: candidate), Self.marks(in: current))
        if counts.0 != counts.1 {
            return counts.0 < counts.1
        }
        // D-238: of texts as plain, a name's comes before a possessive or a clipped word.
        return isName && !isKey.1 && ShortenedSpelling.isPossessiveOrClipped(current)
            && !ShortenedSpelling.isPossessiveOrClipped(candidate)
    }
}
