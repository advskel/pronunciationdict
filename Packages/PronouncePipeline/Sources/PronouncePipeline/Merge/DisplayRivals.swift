import PronounceKit

/// Weighs a person against a name that only the AI gives, where both have one search key: a
/// suggestion shows the better known (REQ-IDX-4, D-525, D-531).
///
/// *Karl Marx* beats *Karlmarx*, and the first name *Araceli* beats the actress Ara Celi.
internal struct DisplayRivals {
    /// What becomes of the key's text once an entry is weighed.
    internal enum Verdict {
        /// The entry's text takes the place of the text so far.
        case taken

        /// The text so far stays.
        case kept

        /// The two are no such rivals, so the texts themselves decide.
        case undecided
    }

    /// The highest popularity of a person so far, or nil for none.
    private var person: Int?

    /// The highest popularity of a name that only the AI gives so far, or nil for none.
    private var rareName: Int?

    /// Whether an entry of another kind, or a name of another source, has the key too.
    private var hasOther = false

    /// Weighs the next entry of the key.
    ///
    /// - Parameters:
    ///   - entry: The entry, in `sort` order.
    ///   - figure: Its popularity for the key (P-SRCH-7).
    /// - Returns: What becomes of the text; a tie goes to the person.
    internal mutating func weigh(_ entry: Entry, figure: Int) -> Verdict {
        let before = self
        if entry.kind == .person {
            person = max(person ?? figure, figure)
            guard !before.hasOther, let name = before.rareName else {
                return .undecided
            }
            // The person takes the text from a name once, and other people are then its equals.
            if let known = before.person, known >= name {
                return .undecided
            }
            return figure >= name ? .taken : .kept
        }
        guard entry.isNameFromAIAlone else {
            hasOther = true
            return .undecided
        }
        rareName = max(rareName ?? figure, figure)
        guard let known = before.person else {
            return .undecided
        }
        if known >= figure {
            return .kept
        }
        // Another name has taken the text already, or another entry's text stands.
        let isFirst = before.rareName.map { $0 <= known } ?? true
        return !before.hasOther && isFirst ? .taken : .undecided
    }
}
