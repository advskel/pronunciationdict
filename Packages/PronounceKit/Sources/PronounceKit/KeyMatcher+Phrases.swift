/// What makes a query of known words a slip in a common phrase (REQ-FLOW-13, P-SRCH-12, D-489).
extension KeyMatcher {
    /// Whether two words are one edit apart: a letter inserted, deleted, or substituted, or two
    /// neighbors swapped (REQ-SRCH-3).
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
        return swapped == other || one.dropFirst() == other.dropFirst()
            || Array(one.dropFirst()) == other || one == Array(other.dropFirst())
    }

    /// The keys that may be the phrase a query of known words is a slip in, P-SRCH-12 near it and
    /// as many that begin with it.
    ///
    /// - Parameter query: What the user submitted.
    /// - Returns: The matches.
    public func phraseCandidates(for query: String) -> [KeyMatch] {
        let count = KitConstants.phraseSlipMatches
        return correctionMatches(of: query, count: count) + prefixMatches(of: query, count: count)
    }

    /// How much more popular a phrase's own word is than the word typed for it, when the phrase is
    /// what a query meant: it has the query's words but for one, which is one edit from the typed
    /// one, or the last, of which only the beginning was typed.
    ///
    /// - Parameters:
    ///   - typed: The query's words, folded (REQ-KEY-5).
    ///   - phrase: The phrase's.
    /// - Returns: The difference in popularity, at least P-SRCH-12, or nil when the query is no
    ///   slip in the phrase.
    public func phraseSlipGain(of typed: [String], to phrase: [String]) -> Int? {
        let changed = zip(typed, phrase).enumerated().filter { $0.element.0 != $0.element.1 }
        guard typed.count == phrase.count, typed.count > 1, changed.count == 1,
            let (place, (word, right)) = changed.first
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
        let gain = (popularity(ofKey: right) ?? least) - (popularity(ofKey: word) ?? least)
        return (isSlip || isCut) && gain >= KitConstants.phraseSlipMargin ? gain : nil
    }
}
