import PronounceKit

/// How an entry that the full-text match found answers a query of several words (REQ-FLOW-11,
/// D-489).
internal enum QueryMatch: Sendable {
    /// It has every typed word whole, and others: *Delano Roosevelt* for "franklin roosevelt".
    case everyWord

    /// It is named just so.
    case namedSo

    /// A typed word only begins one of its words, or none of its spelling's words was typed.
    case other

    /// It is a place whose region was typed in part: "peabody mass" (D-91).
    case placeInRegion

    /// What may follow a person's last name.
    private static let suffixes: Set<String> = ["jr", "sr", "ii", "iii", "iv", "v"]

    /// How an entry answers a query.
    ///
    /// - Parameters:
    ///   - entry: An entry that has each of the query's words as the beginning of one of its own.
    ///   - typed: The query's words, folded (REQ-KEY-5).
    /// - Returns: The way.
    internal static func of(_ entry: Entry, to typed: [String]) -> Self {
        let spellings = wordLists(of: entry.spelling)
        let contexts = wordLists(of: entry.context)
        guard spellings.contains(where: { !Set($0).isDisjoint(with: typed) }) else {
            return .other
        }
        let sorted = typed.sorted()
        let heads = wordLists(of: head(of: entry.context))
        let both = spellings.flatMap { own in contexts.map { own + $0 } }
        if (spellings + contexts + heads + both).contains(where: { $0.sorted() == sorted }) {
            return .namedSo
        }
        // A place may be spelled with one word of its name: *Lauderdale*, Fort Lauderdale (D-521).
        if entry.kind == .place,
            zip(spellings + heads, contexts + contexts)
                .contains(where: { isPlace($0, in: $1, typed: typed) })
        {
            return .placeInRegion
        }
        if entry.kind == .person,
            zip(spellings, heads).contains(where: { isPerson($0, named: $1, typed: typed) })
        {
            return .namedSo
        }
        // A context repeats its spelling's words: *Chi Cao* has no cao twice.
        let every = zip(spellings, contexts).map { own, context in
            context + own.filter { !context.contains($0) }
        }
        return every.contains { holds($0, all: typed) } ? .everyWord : .other
    }

    /// The folded words of a text, and, when a letter of it has another spelling, the words with
    /// that one: *Schröder* is schroder and schroeder (P-KEY-3).
    ///
    /// - Parameter text: A spelling or a context.
    /// - Returns: Both lists, alike when there is no other spelling.
    private static func wordLists(of text: String) -> [[String]] {
        let words = SpellingKeys.typedWords(text)
        return [
            words.map(SpellingKeys.searchKey),
            words.map { SpellingKeys.alternateKey($0) ?? SpellingKeys.searchKey($0) },
        ]
    }

    /// A context up to its first comma or parenthesis: what it names, without its region or
    /// Wikipedia's explanation.
    ///
    /// - Parameter context: The context.
    /// - Returns: The beginning.
    private static func head(of context: String) -> String {
        String(context.prefix { $0 != "," && $0 != "(" })
    }

    /// Whether a query is a place's name with the start of its region.
    ///
    /// - Parameters:
    ///   - spelling: The place's words, those of its spelling or of its whole name.
    ///   - context: Its context's words.
    ///   - typed: The query's words.
    /// - Returns: True for "peabody ma" and Peabody, Massachusetts.
    private static func isPlace(_ spelling: [String], in context: [String], typed: [String])
        -> Bool
    {
        guard !spelling.isEmpty, typed.count > spelling.count, typed.starts(with: spelling) else {
            return false
        }
        var region = context
        for word in spelling {
            if let place = region.firstIndex(of: word) {
                region.remove(at: place)
            }
        }
        return typed.dropFirst(spelling.count).allSatisfy { word in
            region.contains { $0.hasPrefix(word) }
        }
    }

    /// Whether a query is a person's name without its middle names, and the entry says no more
    /// than the typed words or the whole name: "dorothy sayers" and Sayers, Dorothy L. Sayers.
    ///
    /// - Parameters:
    ///   - spelling: The entry's words.
    ///   - named: The words of the person's full name.
    ///   - typed: The query's words.
    /// - Returns: True when it is.
    private static func isPerson(_ spelling: [String], named: [String], typed: [String]) -> Bool {
        guard let first = typed.first, let last = typed.last, spelling.contains(last),
            Set(spelling).isSubset(of: typed) || spelling == named
        else {
            return false
        }
        var full = named
        while let end = full.last, suffixes.contains(end), end != last {
            full.removeLast()
        }
        guard full.count >= typed.count, full.first == first, full.last == last else {
            return false
        }
        var rest = typed[...]
        for word in full where word == rest.first {
            rest.removeFirst()
        }
        return rest.isEmpty
    }

    /// Whether some words hold every typed word, one typed twice twice.
    ///
    /// - Parameters:
    ///   - words: The words.
    ///   - typed: The typed words.
    /// - Returns: True when they do.
    private static func holds(_ words: [String], all typed: [String]) -> Bool {
        var left = words
        for word in typed {
            guard let place = left.firstIndex(of: word) else {
                return false
            }
            left.remove(at: place)
        }
        return true
    }
}
