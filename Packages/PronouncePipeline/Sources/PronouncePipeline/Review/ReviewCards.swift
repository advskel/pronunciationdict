import PronounceFlow
import PronounceKit
import PronounceStore

/// What the app's cards show of a spelling, made by the app's own code (REQ-REV-5, REQ-UI-9 to
/// REQ-UI-11): which entries, in which order, and their American sounds.
internal struct ReviewCards: Sendable {
    /// The app's builder, with the sources' ranks, by which a card chooses a sound's text.
    private static let builder = CardBuilder(
        sources: PipelineConstants.sourceProfiles.map { code, profile in
            DictionarySource(
                code: code,
                name: code.rawValue,
                rank: profile.rank,
                license: "",
                url: "",
                version: "",
                credit: ""
            )
        },
        // D-498 and D-521 changed the app's cards after the review's answers were given.
        isForReview: true
    )

    /// The entries that stand on a card, as places in the group's entries, in the cards' order.
    internal let shown: [Int]

    /// The text of each distinct American sound they have, in the cards' order, by
    /// `SameSoundKey.cardKeys(of:)`.
    internal let sounds: [String]

    /// For each entry of the group, its sounds in its own order, as places in `sounds`; none for
    /// an entry that no card shows.
    internal let soundsOf: [[Int]]

    /// Whether what comes first is a question: the spelling has a second meaning or sound.
    internal var isOrdered: Bool { shown.count > 1 || sounds.count > 1 }

    /// Reads a spelling's cards, as a query in small letters shows them.
    ///
    /// - Parameter group: The spelling.
    internal init(of group: ReviewGroup) {
        let entries = group.entries
        let shownPlaces: [Int]
        let texts: [AmericanIPA]
        if entries.count == 1 {
            shownPlaces = [0]
            texts = entries[0].pronunciations.compactMap(\.americanIPA)
        } else {
            let cards = Self.builder.cards(for: entries, typed: group.key)
            shownPlaces = Self.distinct(
                cards.flatMap(\.entries).compactMap { Self.place(of: $0, in: entries) })
            texts = cards.flatMap(\.pronunciations).compactMap(\.americanIPA)
        }
        let forms = shownPlaces.flatMap { entries[$0].pronunciations.compactMap(\.americanIPA) }
        // A line lists two sounds that a card shows as one, since their IPA differs (D-464).
        let keys = SameSoundKey.cardKeys(of: forms)
        var numbers: [SameSoundKey: Int] = [:]
        var found: [String] = []
        for form in texts + forms {
            if let key = keys[form], numbers[key] == nil {
                numbers[key] = found.count
                found.append(form.text)
            }
        }
        shown = shownPlaces
        sounds = found
        soundsOf = entries.indices.map { index in
            guard shownPlaces.contains(index) else {
                return []
            }
            let own = entries[index].pronunciations.compactMap(\.americanIPA)
            return Self.distinct(own.compactMap { keys[$0].flatMap { numbers[$0] } })
        }
    }

    /// The place of a card's entry among a group's: a card holds an entry with only the
    /// pronunciations it shows.
    ///
    /// - Parameters:
    ///   - shown: The card's entry.
    ///   - entries: The group's entries.
    /// - Returns: The place.
    private static func place(of shown: Entry, in entries: [Entry]) -> Int? {
        entries.firstIndex { entry in
            entry.kind == shown.kind && entry.spelling == shown.spelling
                && entry.context == shown.context && entry.sense == shown.sense
                && entry.detail == shown.detail
                && Set(entry.pronunciations).isSuperset(of: shown.pronunciations)
        }
    }

    /// Values in their order, each once.
    ///
    /// - Parameter values: The values.
    /// - Returns: The first of each.
    private static func distinct(_ values: [Int]) -> [Int] {
        var seen: Set<Int> = []
        return values.filter { seen.insert($0).inserted }
    }
}
