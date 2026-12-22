import PronounceKit

/// Finds the possessives the lookup answers without an entry of their own (REQ-MRG-11, D-400).
///
/// CMUdict lists the possessives of thousands of words and names in small letters. A search key
/// drops the apostrophe, so *massachusetts'* stood beside *Massachusetts* as a second,
/// small-letter one.
internal enum PossessiveFilter {
    /// The entries to leave out.
    ///
    /// None of them counts as an answer for another, so the result does not depend on their
    /// order.
    ///
    /// - Parameters:
    ///   - entries: Every entry, in `sort` order.
    ///   - brands: The merge keys of the possessives that are brands' names, which stay
    ///     (D-410).
    /// - Returns: The places of the ones to leave out.
    internal static func leftOut(among entries: [Entry], keeping brands: Set<ExactText>)
        -> Set<Int>
    {
        var candidates: [Int] = []
        var byKey: [String: [Entry]] = [:]
        for (index, entry) in entries.enumerated() {
            if isCandidate(entry) || isBare(entry),
                !brands.contains(ExactText(SpellingKeys.mergeKey(entry.spelling)))
            {
                candidates.append(index)
            } else {
                byKey[SpellingKeys.searchKey(entry.spelling), default: []].append(entry)
            }
        }
        return Set(
            candidates.filter { index in
                let entry = entries[index]
                return (isBare(entry) && isNoOtherWord(entry, by: byKey))
                    || (isCandidate(entry) && isAnswered(entry, by: byKey))
            })
    }

    /// Whether an entry is the possessive of one word, in any letters, that is not the override
    /// list's (REQ-FLOW-10).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    private static func isBare(_ entry: Entry) -> Bool {
        entry.isBarePossessive
            && !entry.pronunciations.contains { $0.sources.contains(PipelineConstants.override) }
    }

    /// Whether a possessive beside the word it is spelled as without its apostrophe is no other
    /// word: a plural's or a name's own, said nearly as the word is, or not as any of its bases
    /// would have it (REQ-MRG-11, O-253).
    ///
    /// *Karen's* ˈkɛɹənz is another word beside *Karens* kəˈɹɛnz, though the word *karen* is
    /// said kəˈɹɛn: the name is not. *sons'* beside *sons* is that word's own, and *month's*
    /// mɑnθs a slip. One in 's whose base the dictionary lacks stays: nothing tells that it is
    /// wrong. A word that differs in its capitals counts by its first sound alone, since CMUdict
    /// has no capitals: *illinois'* is Illinois's, and *tour's* not that of *Tours* tʊɹ.
    ///
    /// - Parameters:
    ///   - entry: The possessive.
    ///   - byKey: The other entries, by search key, in `sort` order.
    /// - Returns: True when it is no other word; false when there is no such word.
    private static func isNoOtherWord(_ entry: Entry, by byKey: [String: [Entry]]) -> Bool {
        let others = byKey[SpellingKeys.searchKey(entry.spelling)] ?? []
        let bare = entry.spelling.filter { !SpellingKeys.isApostrophe($0) }
        let words = others.filter { other in
            other.isPlain && SpellingKeys.mergeKey(other.spelling) == SpellingKeys.mergeKey(bare)
        }
        guard let sound = entry.pronunciations.lazy.compactMap(\.americanIPA).first,
            !words.isEmpty,
            // D-423: one spelled so too is what the lookup shows for the possessive itself.
            !others.contains(where: { SpellingKeys.isPossessive($0.spelling) })
        else {
            return false
        }
        let isNearWord = words.contains { word in
            let sounds = word.pronunciations.lazy.compactMap(\.americanIPA)
            return ExactText(word.spelling) == ExactText(bare)
                ? sounds.contains { $0.isNearlySame(as: sound) }
                : sounds.first?.isNearlySame(as: sound) == true
        }
        guard !endsInApostrophe(entry.spelling), !isNearWord else {
            return true
        }
        let forms = everyForm(entry.spelling, from: byKey)
        return !forms.isEmpty
            && !forms.contains { form in
                form.pronunciations.contains { $0.americanIPA?.isSameSound(as: sound) == true }
            }
    }

    /// What step 3 would build for a spelling from each plain entry of its bases, taken alone.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - byKey: The entries, by search key, in `sort` order.
    /// - Returns: The forms; none when the dictionary has no base.
    private static func everyForm(_ spelling: String, from byKey: [String: [Entry]]) -> [Entry] {
        InflectionBase.candidates(of: spelling).flatMap { base in
            (byKey[SpellingKeys.searchKey(base.text)] ?? []).filter(\.isPlain).compactMap { entry in
                WordForms.inflection(
                    of: spelling,
                    bases: [(base: base, entries: [entry])],
                    skippingGeneratedOnly: true
                ).entry
            }
        }
    }

    /// What step 3 of the lookup builds for a spelling (`07` §3), its bases in the lookup's order.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - byKey: The entries, by search key, in `sort` order.
    /// - Returns: The form, or nil.
    private static func built(_ spelling: String, from byKey: [String: [Entry]]) -> Entry? {
        let bases = InflectionBase.candidates(of: spelling).map { base in
            let entries = byKey[SpellingKeys.searchKey(base.text)] ?? []
            let places = EntryOrder.places(of: entries, typed: base.text)
            return (base: base, entries: places.map { entries[$0] })
        }
        return WordForms.inflection(of: spelling, bases: bases, skippingGeneratedOnly: true).entry
    }

    /// Whether an entry is a possessive that may be left out: a `word` in small letters that
    /// ends in 's or s', no contraction (P-MRG-1), and not the override list's.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it may be.
    private static func isCandidate(_ entry: Entry) -> Bool {
        entry.kind == .word && !SpellingForm.hasCapital(entry.spelling)
            && SpellingKeys.isPossessive(entry.spelling)
            && !SpellingKeys.isContraction(entry.spelling)
            && !entry.pronunciations.contains { $0.sources.contains(PipelineConstants.override) }
    }

    /// Whether a spelling ends in an apostrophe.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when it does.
    private static func endsInApostrophe(_ spelling: String) -> Bool {
        spelling.last.map(SpellingKeys.isApostrophe) == true
    }

    /// Whether the lookup answers a possessive with its own first sound from other entries: by
    /// the entry of its search key that it shows first for the spelling, when there is any, and
    /// else by step 3 (`07` §1, §3), whose bases come in the lookup's order too (D-423).
    ///
    /// - Parameters:
    ///   - entry: The possessive.
    ///   - byKey: The other entries, by search key, in `sort` order.
    /// - Returns: True when it does.
    private static func isAnswered(_ entry: Entry, by byKey: [String: [Entry]]) -> Bool {
        guard let sound = entry.pronunciations.lazy.compactMap(\.americanIPA).first else {
            return false
        }
        let sameKey = byKey[SpellingKeys.searchKey(entry.spelling)] ?? []
        guard sameKey.isEmpty else {
            let places = EntryOrder.places(of: sameKey, typed: entry.spelling)
            // *queen's* stays while *Queen's*, of a regiment, is what the lookup shows first.
            guard let shown = places.first.map({ sameKey[$0] }),
                let first = shown.pronunciations.first(where: isAmerican)
            else {
                return false
            }
            // *james'* is said ˈdʒeɪmzɪz as well as dʒeɪmz: either is James's possessive.
            let extended =
                endsInApostrophe(entry.spelling)
                ? WordForms.inflected(first, ending: .plural) : nil
            return [first, extended].compactMap { $0?.americanIPA }
                .contains { $0.isSameSound(as: sound) }
        }
        let form = built(entry.spelling, from: byKey)
        return form?.pronunciations.first?.americanIPA?.isSameSound(as: sound) == true
    }

    /// Whether a pronunciation is American English.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: True when it is.
    private static func isAmerican(_ pronunciation: Pronunciation) -> Bool {
        pronunciation.language.isAmericanEnglish
    }
}
