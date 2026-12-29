/// A word that a one-word query may be an inflection of, with the ending taken off (REQ-WF-1).
public struct InflectionBase: Sendable, Hashable {
    /// The ways an ending comes off, in the order they are tried (REQ-WF-1, D-244), each only
    /// where English has it (D-513): "adamss" is no plural of *Adams*, and "richardd" no past
    /// tense.
    private static let rules: [InflectionRule] = [
        InflectionRule(suffix: "s", replacement: "", ending: .plural, undoublesStem: false)
            .never(after: ["s", "x", "z", "ch", "sh"]),
        InflectionRule(suffix: "es", replacement: "", ending: .plural, undoublesStem: false),
        InflectionRule(suffix: "ies", replacement: "y", ending: .plural, undoublesStem: false),
        InflectionRule(possessiveOf: .plural),
        InflectionRule(suffix: "d", replacement: "", ending: .past, undoublesStem: false)
            .only(after: ["e"]),
        InflectionRule(suffix: "ed", replacement: "", ending: .past, undoublesStem: true),
        InflectionRule(suffix: "ied", replacement: "y", ending: .past, undoublesStem: false),
        InflectionRule(suffix: "ing", replacement: "e", ending: .ing, undoublesStem: false),
        InflectionRule(suffix: "ing", replacement: "", ending: .ing, undoublesStem: true),
    ]

    /// The base as typed, with the query's letters and case.
    public let text: String

    /// The ending taken off.
    public let ending: InflectionEnding

    /// Makes a base.
    ///
    /// - Parameters:
    ///   - text: The base as typed.
    ///   - ending: The ending taken off.
    public init(text: String, ending: InflectionEnding) {
        self.text = text
        self.ending = ending
    }

    /// The bases of a one-word query, in the order REQ-WF-1 tries them (D-244).
    ///
    /// The order: without a final
    /// "s"; without "es"; "ies" as "y"; without a typed "'s" or "s'"; without "d"; without
    /// "ed"; "ied" as "y"; without "ing" plus "e"; without "ing". For "ed" and "ing", the base
    /// with a doubled final consonant undone comes right after the base that keeps it.
    ///
    /// The ending is judged after the characters at the end that the search key ignores, such
    /// as a period or a question mark, are dropped; an apostrophe stays, as a possessive's
    /// (REQ-KEY-1, R3-12).
    ///
    /// Only bases whose search key has at least P-WF-1 letters are given, each text once.
    ///
    /// - Parameter query: The query as typed.
    /// - Returns: The bases, in order.
    public static func candidates(of query: String) -> [Self] {
        let typed = query.trimmingCharacters(in: .whitespaces)
        // REQ-KEY-1: what the search key deletes does not hide the ending (R3-12).
        let characters = Array(SpellingKeys.withoutIgnoredEnd(typed))
        var bases: [Self] = []
        for rule in rules {
            for stem in rule.stems(of: characters) {
                let base = String(stem.reversed().drop(while: SpellingKeys.isApostrophe).reversed())
                let candidate = Self(text: base, ending: rule.ending)
                // P-WF-1: a base has at least so many letters in its search key.
                if SpellingKeys.searchKey(base).count >= KitConstants.shortestBase,
                    !bases.contains(candidate)
                {
                    bases.append(candidate)
                }
            }
        }
        return bases
    }
}
