import PronounceKit

/// Makes the changes two reviewers agree on in one spelling's entries (REQ-REV-12).
internal struct ReviewApplication {
    /// An entry, with its place in the group's own order; 0 for one that is added.
    private struct Placed {
        /// The entry.
        var entry: Entry

        /// Its place.
        let place: Int
    }

    /// The entries as they become, in `sort` order.
    private var placed: [Placed]

    /// The spelling a line gives, which an added word takes.
    private let headline: String

    /// What was made, by the report's names.
    internal private(set) var made: [String] = []

    /// How many changes were not made, since they would make two entries alike (REQ-ENT-2),
    /// leave the spelling without an entry, or break a rule of an entry.
    internal private(set) var impossible = 0

    /// The entries.
    internal var entries: [Entry] { placed.map(\.entry) }

    /// Begins with a spelling's entries.
    ///
    /// - Parameter spelling: The spelling.
    internal init(_ spelling: ReviewSpelling) {
        placed = zip(spelling.group.entries, spelling.group.places).map(Placed.init)
        headline = spelling.question.spelling
    }

    /// Makes changes: what an entry is, then its sounds, then what is added and left out, and the
    /// order last.
    ///
    /// - Parameter changes: The changes, in the order `ReviewSpelling.changes(by:)` gives them.
    internal mutating func make(_ changes: [ReviewChange]) {
        let isLast = { (change: ReviewChange) in
            if case .fix(let fix) = change { fix.isGone } else { false }
        }
        let isOrder = { (change: ReviewChange) in
            if case .order = change { true } else { false }
        }
        let others = changes.filter { !isLast($0) && !isOrder($0) }
        for change in others + changes.filter(isLast) + changes.filter(isOrder) {
            var next = self
            let isMade = next.apply(change)
            // REQ-ENT-2: two entries never become alike.
            if isMade, (try? Merger.checkDistinct(next.entries)) != nil {
                self = next
                made.append(change.name)
            } else {
                impossible += 1
            }
        }
    }

    /// Makes one change.
    ///
    /// - Parameter change: The change.
    /// - Returns: False when it cannot be made.
    private mutating func apply(_ change: ReviewChange) -> Bool {
        switch change {
        case .addition(let addition):
            return add(addition)

        case .explainer(let place, let text):
            // REQ-REV-13: confirmed by the definitions, it has no mark.
            return revise(at: place) { entry in
                try entry.with(detail: text, isDetailFromAI: false)
            }

        case .fix(let fix) where fix.isGone:
            guard placed.count > 1, let index = index(of: fix.meaning) else {
                return false
            }
            placed.remove(at: index)
            return true

        case .fix(let fix):
            return revise(at: fix.meaning) { entry in try entry.with(fix) }

        case .order(let places):
            let named = places.compactMap { place in placed.first { $0.place == place } }
            placed = named + placed.filter { !places.contains($0.place) }
            return !named.isEmpty

        case .removal(let place, let ipa):
            return revise(at: place) { entry in try entry.without(ipa) }

        case .replacement(let place, let ipa, let other):
            let others = entries
            return revise(at: place) { entry in
                try entry.replacing(ipa, by: other, from: others)
            }

        case .sound(let place, let ipa):
            let others = entries
            return revise(at: place) { entry in try entry.leading(with: ipa, from: others) }
        }
    }

    /// The index of a meaning's entry.
    ///
    /// - Parameter place: Its place in the group's own order.
    /// - Returns: The index, or nil when it was left out.
    private func index(of place: Int) -> Int? {
        placed.firstIndex { $0.place == place }
    }

    /// Changes one entry.
    ///
    /// - Parameters:
    ///   - place: Its place in the group's own order.
    ///   - changed: What gives the changed entry.
    /// - Returns: False when there is no such entry or it would break a rule.
    private mutating func revise(at place: Int, by changed: (Entry) throws -> Entry) -> Bool {
        guard let index = index(of: place), let entry = try? changed(placed[index].entry) else {
            return false
        }
        placed[index].entry = entry
        return true
    }

    /// Adds a meaning, whose pronunciation is the AI's (REQ-REV-12, REQ-GEN-7).
    ///
    /// - Parameter addition: The meaning.
    /// - Returns: False when it would break a rule.
    private mutating func add(_ addition: ReviewAddition) -> Bool {
        guard let kind = EntryKind(code: addition.kind),
            let sound = try? Pronunciation.reviewers(addition.ipa),
            let entry = try? Entry(
                spelling: spelling(of: kind),
                kind: kind,
                pronunciations: [sound],
                context: addition.series ?? "",
                detail: addition.detail,
                isDetailFromAI: addition.detail != nil
            )
        else {
            return false
        }
        placed.append(Placed(entry: entry, place: 0))
        return true
    }

    /// The spelling of an added meaning: a word, a medicine, and a thing of science as the line
    /// has it, anything else with its capitals, from an entry that has them.
    ///
    /// - Parameter kind: The kind.
    /// - Returns: The spelling.
    private func spelling(of kind: EntryKind) -> String {
        guard ![.word, .medicine, .science].contains(kind) else {
            return headline
        }
        return entries.first { SpellingForm.hasCapital($0.spelling) }?.spelling
            ?? NameCapitals.capitalized(headline)
    }
}
