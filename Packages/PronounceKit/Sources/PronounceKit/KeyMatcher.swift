/// Finds the search keys that a query typed so far could be the start of, as suggestions
/// (`07` §2, REQ-SRCH-2, REQ-SRCH-3).
///
/// It works on the folded query, its search key (REQ-KEY-1), over Unicode code points. Keys
/// that start with it cost nothing; keys whose beginning is within the edits that P-SRCH-3
/// allows cost what P-SRCH-4 charges for their cheapest beginning (D-236). Both kinds are found
/// separately, so that full-text matches can stand between them (D-237).
public struct KeyMatcher: Sendable {
    /// The keys.
    internal let list: SearchKeyList

    /// Makes a matcher over a key list.
    ///
    /// - Parameter list: The keys, in code-point order.
    public init(list: SearchKeyList) {
        self.list = list
    }

    /// The edits P-SRCH-3 allows a query: none for one or two letters and digits in its search
    /// key, one for three or four, two for five or more (D-236).
    ///
    /// The letters are counted as the walk counts them, as code points (R3-36).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The number of edits.
    public static func allowedEdits(for query: String) -> Int {
        let length = SpellingKeys.searchKey(query).unicodeScalars.count
        if length >= KitConstants.twoEditLength {
            return KitConstants.mostEdits
        }
        return length >= KitConstants.oneEditLength ? 1 : 0
    }

    /// The keys that start with a query's search key, best first: by popularity, then length,
    /// then code points (REQ-SRCH-2).
    ///
    /// - Parameters:
    ///   - query: What the user typed.
    ///   - count: The most matches to give.
    ///   - skipping: Texts already listed, which are not given again (D-237).
    /// - Returns: The matches, each text once, all of cost 0; none when the search key is empty.
    public func prefixMatches(of query: String, count: Int, skipping: Set<String> = [])
        -> [KeyMatch]
    {
        let key = Array(SpellingKeys.searchKey(query).utf8)
        guard !key.isEmpty else {
            return []
        }
        var picks = MatchPicks(list: list, capacity: count, skipping: skipping)
        for index in prefixRange(of: key) {
            if index.isMultiple(of: TypoWalk.cancellationInterval), Task.isCancelled {
                return []
            }
            picks.consider(index, cost: 0)
        }
        return picks.matches
    }

    /// The keys of `prefixMatches(of:count:skipping:)` with what ranks them, to be ranked with
    /// keys the list does not have (REQ-SRCH-2, D-404).
    ///
    /// - Parameters:
    ///   - query: What the user typed.
    ///   - count: The most keys to give.
    /// - Returns: The keys, best first, each text once.
    public func prefixKeys(of query: String, count: Int) -> [PrefixKey] {
        prefixMatches(of: query, count: count).map { match in
            PrefixKey(
                key: list.key(at: match.index),
                popularity: list.popularity(at: match.index),
                text: match.text
            )
        }
    }

    /// The keys that do not start with a query's search key but have a beginning within the
    /// edits P-SRCH-3 allows, best first: by cost, then popularity, then length, then code
    /// points (REQ-SRCH-2, REQ-SRCH-3, D-236).
    ///
    /// A cancelled task gets no matches (REQ-SRCH-5).
    ///
    /// - Parameters:
    ///   - query: What the user typed.
    ///   - count: The most matches to give.
    ///   - skipping: Texts already listed, which are not given again (D-237).
    /// - Returns: The matches, each text once; none when no edit is allowed.
    public func typoMatches(of query: String, count: Int, skipping: Set<String> = [])
        -> [KeyMatch]
    {
        let key = SpellingKeys.searchKey(query)
        let edits = Self.allowedEdits(for: query)
        guard edits > 0, count > 0 else {
            return []
        }
        var walk = TypoWalk(
            list: list,
            query: key.unicodeScalars.map(\.value),
            edits: edits,
            picks: MatchPicks(list: list, capacity: count, skipping: skipping),
            wholeKeys: false
        )
        return walk.run()
    }

    /// The whole keys within the edits P-SRCH-3 allows of a query's whole search key, for typo
    /// correction on submit, best first: by cost, then popularity, then length, then code
    /// points, each display text once at its lowest cost (REQ-SRCH-4, D-249).
    ///
    /// The query's own key costs nothing and is never given. A cancelled task gets no matches.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - count: The most matches to give.
    ///   - skipping: Texts that are not given, such as a correction turned down (D-249).
    /// - Returns: The matches; none when no edit is allowed.
    public func correctionMatches(of query: String, count: Int, skipping: Set<String> = [])
        -> [KeyMatch]
    {
        wholeKeyMatches(
            of: query, edits: Self.allowedEdits(for: query), count: count, skipping: skipping)
    }

    /// The whole keys within some edits of a query, best first.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - edits: The most edits; the fewer, the faster.
    ///   - count: The most matches to return.
    ///   - skipping: Keys to leave out.
    /// - Returns: The matches; none for no edits.
    internal func wholeKeyMatches(
        of query: String, edits: Int, count: Int, skipping: Set<String>
    ) -> [KeyMatch] {
        guard edits > 0, count > 0 else {
            return []
        }
        var walk = TypoWalk(
            list: list,
            query: SpellingKeys.searchKey(query).unicodeScalars.map(\.value),
            edits: edits,
            picks: MatchPicks(list: list, capacity: count, skipping: skipping),
            wholeKeys: true
        )
        return walk.run()
    }

    /// Step 4 for a submitted query: its whole-key matches, the automatic correction P-SRCH-5
    /// allows, if any, and up to P-SRCH-6 "Did you mean" words (REQ-SRCH-4).
    ///
    /// The app's lookup and the pipeline's `gaps` both call it, so that both decide alike
    /// (D-317, D-354).
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - skipping: Texts that are not given, such as a correction turned down (D-249, D-285).
    /// - Returns: The correction, if any, and the "Did you mean" words.
    public func correction(of query: String, skipping: Set<String> = []) -> TypoCorrection {
        correction(of: query, among: nearest(to: query, skipping: skipping))
    }

    /// The whole keys near a query, the best P-SRCH-5 of them, from which its correction, what is
    /// offered, and the phrase it may be a slip in are picked: one walk over the list for all.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - skipping: Texts already turned down, which are never held (REQ-FLOW-6).
    /// - Returns: The matches, best first.
    public func nearest(to query: String, skipping: Set<String> = []) -> [KeyMatch] {
        correctionMatches(of: query, count: KitConstants.correctionMatches, skipping: skipping)
    }

    /// The correction of a query among the whole keys near it.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - near: The keys near it, as `nearest(to:skipping:)` gives them.
    /// - Returns: The correction, if P-SRCH-5 allows one, and what is offered.
    public func correction(of query: String, among near: [KeyMatch]) -> TypoCorrection {
        let automatic = automaticCorrection(in: near)
        // D-488: a Chinese name one letter from another is another name: *Zhenyi* is no *Zhenyu*.
        let isAnotherName =
            automatic.flatMap { PinyinReading(clearly: $0.text) } != nil
            && PinyinReading(clearly: query) != nil
        return TypoCorrection(
            automatic: isAnotherName ? nil : automatic, didYouMean: offered(near))
    }

    /// What is offered of some matches (P-SRCH-6): the best, but the least popular of them gives
    /// way to the most popular match at most 0.5 dearer than the best, when that is at least 42
    /// more popular, as D-307 has it: *water* for "watr", not *wart* (REQ-SRCH-4, D-521).
    ///
    /// - Parameter matches: The matches, best first.
    /// - Returns: At most P-SRCH-6 of them.
    internal func offered(_ matches: [KeyMatch]) -> [KeyMatch] {
        let popularity = { (match: KeyMatch) in list.popularity(at: match.index) }
        var best = Array(matches.prefix(KitConstants.didYouMeanCount))
        guard let first = best.first,
            let least = best.indices.min(by: { popularity(best[$0]) < popularity(best[$1]) }),
            let meant = matches.dropFirst(best.count)
                .filter({ $0.cost <= first.cost + KitConstants.automaticCorrectionRivalCost })
                .max(by: { popularity($0) < popularity($1) }),
            popularity(meant)
                >= popularity(best[least]) + KitConstants.automaticCorrectionRivalMargin
        else {
            return best
        }
        best.remove(at: least)
        return best + [meant]
    }

    /// The match to correct to automatically, if P-SRCH-5 allows one: the best match's cost is
    /// at most 0.5 and its popularity at least 64 (D-245), or its cost at most 1.0 and its
    /// popularity at least 110, that of a common word or name (D-490); any other match at that cost
    /// is at least 42 less popular (D-353); and no match at most 0.5 dearer is 42 or more more
    /// popular (D-307).
    ///
    /// - Parameter matches: Matches from `correctionMatches`, best first, with room for at
    ///   least two.
    /// - Returns: The correction, or nil.
    public func automaticCorrection(in matches: [KeyMatch]) -> KeyMatch? {
        guard let best = matches.first, best.cost <= KitConstants.automaticCorrectionCost,
            list.popularity(at: best.index)
                >= (best.cost <= KitConstants.tinySlipCost
                    ? KitConstants.automaticCorrectionPopularity
                    : KitConstants.commonCorrectionPopularity)
        else {
            return nil
        }
        let popularity = list.popularity(at: best.index)
        let margin = KitConstants.automaticCorrectionRivalMargin
        // D-353: of matches that share the lowest cost, the most popular still wins when it is
        // at least 42 more popular than every other. The matches come by cost, then
        // popularity, so the second is the most popular of the others at that cost.
        if matches.count > 1, matches[1].cost <= best.cost,
            list.popularity(at: matches[1].index) + margin > popularity
        {
            return nil
        }
        // D-307: a far more popular match nearly as cheap is likely what was meant: *Arther*
        // is not corrected to *aether* when *Arthur* is 0.5 dearer.
        if matches.dropFirst().contains(where: { rival in
            rival.cost <= best.cost + KitConstants.automaticCorrectionRivalCost
                && list.popularity(at: rival.index) >= popularity + margin
        }) {
            return nil
        }
        return best
    }

    /// The popularity of a key, if the list has it (P-SRCH-7), as D-246 ranks a compound's
    /// parts.
    ///
    /// - Parameter key: A search key.
    /// - Returns: Its popularity, or nil when the list has no such key.
    public func popularity(ofKey key: String) -> Int? {
        let bytes = Array(key.utf8)
        let index = list.firstIndex(in: 0..<list.count) { index in
            !list.keyBytes(at: index).lexicographicallyPrecedes(bytes)
        }
        guard index < list.count, list.keyBytes(at: index).elementsEqual(bytes) else {
            return nil
        }
        return list.popularity(at: index)
    }

    /// The search key of a match, to read its entries.
    ///
    /// - Parameter match: A match from this matcher.
    /// - Returns: Its key.
    public func key(of match: KeyMatch) -> String {
        list.key(at: match.index)
    }

    /// Whether the list has a key.
    ///
    /// - Parameter key: A search key.
    /// - Returns: True when the list has it.
    public func contains(key: String) -> Bool {
        popularity(ofKey: key) != nil
    }

    /// The places of the keys that start with some bytes.
    ///
    /// - Parameter prefix: The bytes.
    /// - Returns: The places, a run of the list.
    private func prefixRange(of prefix: [UInt8]) -> Range<Int> {
        let lower = list.firstIndex(in: 0..<list.count) { index in
            !list.keyBytes(at: index).lexicographicallyPrecedes(prefix)
        }
        let upper = list.firstIndex(in: lower..<list.count) { index in
            !list.keyBytes(at: index).starts(with: prefix)
        }
        return lower..<upper
    }
}
