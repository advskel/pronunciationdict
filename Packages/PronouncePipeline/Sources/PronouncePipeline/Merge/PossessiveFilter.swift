import PronounceKit

/// Finds the possessives the lookup answers without an entry of their own (REQ-MRG-11, D-400).
///
/// CMUdict lists the possessives of thousands of words and names in small letters. A search key
/// drops the apostrophe, so *massachusetts'* stood beside *Massachusetts* as a second,
/// small-letter one.
internal enum PossessiveFilter {
    /// The letter a possessive ends in, before or after its apostrophe.
    private static let possessiveLetter: Character = "s"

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
            if isCandidate(entry),
                !brands.contains(ExactText(SpellingKeys.mergeKey(entry.spelling)))
            {
                candidates.append(index)
            } else {
                byKey[SpellingKeys.searchKey(entry.spelling), default: []].append(entry)
            }
        }
        return Set(candidates.filter { isAnswered(entries[$0], by: byKey) })
    }

    /// Whether an entry is a possessive that may be left out: a `word` in small letters that
    /// ends in 's or s', no contraction (P-MRG-1), and not the override list's.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it may be.
    private static func isCandidate(_ entry: Entry) -> Bool {
        let spelling = SpellingKeys.plainApostrophes(entry.spelling)
        return entry.kind == .word && !SpellingForm.hasCapital(spelling) && isPossessive(spelling)
            && !PipelineConstants.contractions.contains(spelling)
            && !entry.pronunciations.contains { $0.sources.contains(PipelineConstants.override) }
    }

    /// Whether a spelling ends in an s and an apostrophe, in either order.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True for *abbott's* and *texas'*.
    private static func isPossessive(_ spelling: String) -> Bool {
        guard let last = spelling.last, let before = spelling.dropLast().last else {
            return false
        }
        return (last == possessiveLetter && SpellingKeys.isApostrophe(before))
            || endsInApostrophe(spelling) && before == possessiveLetter
    }

    /// Whether a spelling ends in an apostrophe.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when it does.
    private static func endsInApostrophe(_ spelling: String) -> Bool {
        spelling.last.map(SpellingKeys.isApostrophe) == true
    }

    /// Whether the lookup answers a possessive with its own first sound from other entries: by
    /// the entries of its search key when it has any, and else by step 3 (`07` §1, §3).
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
            let firsts = sameKey.compactMap { $0.pronunciations.first(where: isAmerican) }
            // *james'* is said ˈdʒeɪmzɪz as well as dʒeɪmz: either is James's possessive.
            let extended =
                endsInApostrophe(entry.spelling)
                ? firsts.compactMap { WordForms.inflected($0, ending: .plural) } : []
            return (firsts + extended).compactMap(\.americanIPA)
                .contains { $0.isSameSound(as: sound) }
        }
        let bases = InflectionBase.candidates(of: entry.spelling).map { base in
            (base: base, entries: byKey[SpellingKeys.searchKey(base.text)] ?? [])
        }
        let built = WordForms.inflection(
            of: entry.spelling, bases: bases, skippingGeneratedOnly: true)
        return built.entry?.pronunciations.first?.americanIPA?.isSameSound(as: sound) == true
    }

    /// Whether a pronunciation is American English.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: True when it is.
    private static func isAmerican(_ pronunciation: Pronunciation) -> Bool {
        pronunciation.language.isAmericanEnglish
    }
}
