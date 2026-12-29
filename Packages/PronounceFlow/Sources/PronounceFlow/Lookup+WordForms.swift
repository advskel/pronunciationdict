import PronounceKit
import PronounceStore

/// Steps 3 and 5 of the lookup, which build an entry from the entries of known words (`07` §3).
extension Lookup {
    /// The two parts of a compound as the query spells them, so that each part's entries come
    /// in step 1's order for what was typed (D-277): *padstand* is built from *pad*, not PAD.
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - split: The split of its search key.
    /// - Returns: The parts as typed, without the characters at their ends that a search key
    ///   ignores; the keys themselves when the query's letters do not part at the split.
    internal static func typedParts(of typed: String, split: CompoundSplit)
        -> (first: String, second: String)
    {
        var end = typed.startIndex
        while end < typed.endIndex {
            typed.formIndex(after: &end)
            if SpellingKeys.searchKey(String(typed[..<end])) == split.first {
                return (keyed(typed[..<end]), keyed(typed[end...]))
            }
        }
        return (split.first, split.second)
    }

    /// A part of a query without the characters at its ends that a search key ignores, such as
    /// a period (REQ-KEY-1).
    ///
    /// - Parameter part: The part as typed.
    /// - Returns: The part from its first to its last character that the search key keeps.
    internal static func keyed(_ part: Substring) -> String {
        let ignored: (Character) -> Bool = { SpellingKeys.searchKey(String($0)).isEmpty }
        return String(part.drop(while: ignored).reversed().drop(while: ignored).reversed())
    }

    /// Step 1's answer for a possessive typed with its apostrophe, when the entries of its key,
    /// which drops it, are something else: *elmo's* is no *Elmos* (REQ-FLOW-9, D-407).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - found: The entries of its search key.
    /// - Returns: The possessive that step 3 builds, or nil when `found` answers the query: it is
    ///   no possessive, an entry is spelled with an apostrophe too, an entry has the
    ///   possessive's sound, or step 3 builds none from a source other than the AI answers.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func possessive(_ typed: String, found: [Entry]) async throws(DictionaryReadError)
        -> Entry?
    {
        guard SpellingKeys.endsInPossessive(typed),
            !found.contains(where: { $0.spelling.contains(where: SpellingKeys.isApostrophe) }),
            // R6-32: the form is spelled without a sign typed after it, as in *elmo's?*.
            let built = try await inflection(
                of: SpellingKeys.withoutIgnoredEnd(typed), skipsGeneratedOnly: { true }),
            let sound = built.pronunciations.first?.americanIPA
        else {
            return nil
        }
        let isAnswered = found.contains { entry in
            entry.pronunciations.contains { $0.americanIPA?.isSameSound(as: sound) == true }
        }
        return isAnswered ? nil : built
    }

    /// Step 3: an inflection of a one-word query (REQ-WF-1 to -3).
    ///
    /// The bases are tried as `WordForms.inflection(of:bases:skipsGeneratedOnly:)` tries them,
    /// as `gaps` does too (D-244, D-354); a base's entries come in step 1's order for the base
    /// as typed (D-248, D-277).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - skipsGeneratedOnly: Whether a base only the AI answers give is passed over (D-353);
    ///     asked only when such a base would be used.
    /// - Returns: The derived entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func inflection(of typed: String, skipsGeneratedOnly: () async -> Bool)
        async throws(DictionaryReadError) -> Entry?
    {
        var basesRead: [(base: InflectionBase, entries: [Entry])] = []
        for base in InflectionBase.candidates(of: typed) {
            let entries = try await exact.entries(for: base.text)
            basesRead.append(
                (base, await withoutRareNames(entries, base: base.text, typed: typed)))
        }
        return await WordForms.inflection(
            of: typed, bases: basesRead, skipsGeneratedOnly: skipsGeneratedOnly)
    }

    /// Step 5 for one word: a compound of two words, in small letters or as typed, split by D-246
    /// (REQ-WF-4, D-407).
    ///
    /// Each part's entries come in step 1's order for the part as the query spells it (D-277).
    /// Without the key list there is no compound: no read gives one key's popularity (D-278).
    ///
    /// - Parameter typed: The query as typed.
    /// - Returns: The composed entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func compound(of typed: String) async throws(DictionaryReadError) -> Entry? {
        // D-278: skipped when the key list failed to load, as step 4 is.
        guard let matcher = await matcher() else {
            return nil
        }
        let key = SpellingKeys.searchKey(typed)
        let splits = CompoundSplit.ranked(of: key) { matcher.popularity(ofKey: $0) }
        for split in splits {
            let parts = Self.typedParts(of: typed, split: split)
            let first = WordForms.compoundPart(
                in: try await exact.entries(forKey: split.first, typed: parts.first),
                typed: parts.first)
            let second = WordForms.compoundPart(
                in: try await exact.entries(forKey: split.second, typed: parts.second),
                typed: parts.second)
            if let first, let second,
                let composed = WordForms.compound(spelling: typed, first: first, second: second)
            {
                return composed
            }
        }
        return nil
    }

    /// The entry a phrase takes for one of its words that has entries (REQ-WF-5, D-418).
    ///
    /// A word in small letters is the plain entry spelled exactly so: the *job* of "nice job" is
    /// the everyday word, not the surname. Any other word, and one without such an entry, is the
    /// first plain entry in `sort` order, which is of the spelling's main kind (REQ-IDX-3), those
    /// spelled as typed apart from case before any other: *kline* is Kline, not *k-line*; one of
    /// that kind spelled exactly as typed comes before it (D-277). A
    /// possessive is what it would be alone (REQ-FLOW-9): the form that step 3 builds, or the
    /// first plain entry in step 1's order, so that *levi's* is Levi's and not Levis.
    ///
    /// - Parameter word: The word as typed.
    /// - Returns: The entry, or nil when no plain entry has the word's key.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func part(for word: String) async throws(DictionaryReadError) -> Entry? {
        var found = try await exact.sortedEntries(for: word)
        if word.contains(where: SpellingKeys.isHyphen) {
            // D-491: *ad-Din* is no *add-in*.
            found.removeAll { entry in
                let own = SpellingKeys.tokens(entry.spelling)
                return own.count > 1 && own != SpellingKeys.tokens(word)
            }
        }
        if !found.isEmpty, SpellingKeys.endsInPossessive(word) {
            if let built = try await possessive(word, found: found) {
                return built
            }
            let bare = SpellingKeys.withoutIgnoredEnd(word)
            let first = EntryOrder.places(of: found, typed: bare).first { found[$0].isPlain }
            return first.map { found[$0] }
        }
        let plain = found.filter(\.isPlain)
        // REQ-KEY-1: a sign typed beside the word, as in "nice job?", is no part of it.
        let bare = Self.keyed(word[...])
        // D-460: a word typed without an accent says nothing of accents, so the *pate* of "duck
        // pate" may be *pâté*, whichever the review put first.
        let written = { (entry: Entry) in SpellingKeys.compared(entry.spelling, with: word) }
        let asTyped = plain.filter { entry in
            [word, bare].contains { SpellingKeys.sameIgnoringCase(written(entry), $0) }
        }
        let small =
            word == word.lowercased()
            ? asTyped.first { written($0) == word } ?? asTyped.first { written($0) == bare } : nil
        // D-277: of the main kind's, IT typed so is the abbreviation, though *it* sorts first
        // (REQ-IDX-3).
        let exact = asTyped.first { entry in
            entry.kind == asTyped.first?.kind && [word, bare].contains(written(entry))
        }
        // D-521: the search key drops the sign of *+2*, which is no 2.
        let isNumber = bare.allSatisfy(\.isNumber)
        return small ?? exact ?? asTyped.first ?? (isNumber ? nil : plain.first)
    }
}
