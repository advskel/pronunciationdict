/// What makes a query of known words a slip in a common phrase (REQ-FLOW-13, P-SRCH-12, D-489),
/// and a rare name one in a common word or name (REQ-FLOW-3, P-SRCH-13, D-497).
extension KeyMatcher {
    /// Whether two words are one edit apart: a letter inserted, deleted, or substituted, two
    /// neighbors swapped, or a letter typed two places from where it belongs (REQ-SRCH-3, D-524).
    ///
    /// - Parameters:
    ///   - first: One word's letters.
    ///   - second: The other's.
    /// - Returns: False for equal words too.
    private static func isOneEdit(_ first: [Character], _ second: [Character]) -> Bool {
        guard first != second else {
            return false
        }
        let shared = zip(first, second).prefix { $0 == $1 }.count
        let one = Array(first.dropFirst(shared))
        let other = Array(second.dropFirst(shared))
        var swapped = one
        if swapped.count > 1 {
            swapped.swapAt(0, 1)
        }
        return swapped == other || isMoved(one, other) || one.dropFirst() == other.dropFirst()
            || Array(one.dropFirst()) == other || one == Array(other.dropFirst())
    }

    /// Whether one of a word's first three letters stands two places from where it does in the
    /// other word, the rest being the same (D-524).
    ///
    /// - Parameters:
    ///   - first: One word's letters.
    ///   - second: The other's.
    /// - Returns: True for *chit* and *hitc*, but not for a swap of neighbors.
    private static func isMoved(_ first: [Character], _ second: [Character]) -> Bool {
        let count = TypoColumns.turned
        guard first.count == second.count, first.count >= count,
            first.dropFirst(count) == second.dropFirst(count)
        else {
            return false
        }
        let one = first.prefix(count)
        let other = second.prefix(count)
        return one.dropFirst() + one.prefix(1) == other || one.suffix(1) + one.dropLast() == other
    }

    /// The keys that may be the phrase a query of known words is a slip in: those near it, and
    /// P-SRCH-12 that begin with it.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - near: The whole keys near it, as `nearest(to:)` gives them.
    /// - Returns: The matches.
    public func phraseCandidates(for query: String, near: [KeyMatch]) -> [KeyMatch] {
        let count = KitConstants.phraseSlipMatches
        return near.prefix(count) + prefixMatches(of: query, count: count)
    }

    /// How much more popular a phrase's own word is than the word typed for it, when the phrase is
    /// what a query meant: it has the query's words but for one, which is one edit from the typed
    /// one, or the last, of which only the beginning was typed.
    ///
    /// - Parameters:
    ///   - typed: The query's words, folded (REQ-KEY-5).
    ///   - phrase: The phrase's.
    /// - Returns: The difference in popularity, at least P-SRCH-12, or nil when the query is no
    ///   slip in the phrase; a numeral is none: "mark ii" is not *Mark VII*.
    public func phraseSlipGain(of typed: [String], to phrase: [String]) -> Int? {
        let changed = zip(typed, phrase).enumerated().filter { $0.element.0 != $0.element.1 }
        guard typed.count == phrase.count, typed.count > 1, changed.count == 1,
            let (place, (word, right)) = changed.first, !NameNumeral.isNumeral(word)
        else {
            return nil
        }
        let isSlip =
            right.count >= KitConstants.shortestSlippedWord
            && Self.isOneEdit(Array(word), Array(right))
        let isCut =
            place == typed.count - 1 && word.count >= KitConstants.shortestCutWord
            && right.hasPrefix(word)
        let least = KitConstants.popularityRange.lowerBound
        let known = popularity(ofKey: word) ?? least
        let gain = (popularity(ofKey: right) ?? least) - known
        // D-510: a common word is what was meant, *wine* and not *fine* in "dry wine".
        return (isSlip || isCut) && known < KitConstants.commonPhraseWord
            && gain >= KitConstants.phraseSlipMargin ? gain : nil
    }

    /// The much more common words and names that a rare name is one edit from, best first:
    /// *William* for *Wiliam*. `offered(_:)` picks those that are shown.
    ///
    /// A Chinese name one letter from another is another name (D-488).
    ///
    /// - Parameters:
    ///   - query: The name as typed.
    ///   - popularity: The name's own popularity (P-SRCH-7).
    /// - Returns: The matches; none for a name about as common as every one near it.
    public func commonNeighbors(of query: String, popularity: Int) -> [KeyMatch] {
        let key = Array(SpellingKeys.searchKey(query))
        let isPinyin = PinyinReading(clearly: query) != nil
        // P-DEV-4: only one edit is asked for, since every rare name waits for this.
        return wholeKeyMatches(
            of: query,
            edits: min(1, Self.allowedEdits(for: query)),
            count: KitConstants.rareNameMatches,
            skipping: []
        )
        .filter { match in
            list.popularity(at: match.index) >= popularity + KitConstants.rareNameMargin
                && Self.isOneEdit(key, Array(self.key(of: match)))
                && !(isPinyin && PinyinReading(clearly: match.text) != nil)
        }
    }
}
