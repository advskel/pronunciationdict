import PronounceKit

/// Makes the changes two reviewers agree on in one spelling's entries (REQ-REV-12).
internal struct ReviewApplication {
    /// An entry, with where it stood.
    private struct Placed {
        /// The entry.
        var entry: Entry

        /// The places, in the group's own order, of the entries it was made of: two when a change
        /// made them one, none when it is added.
        var places: [Int]

        /// Whether no card shows it.
        ///
        /// - Parameter hidden: The places of the entries that no card shows.
        /// - Returns: True when it was made of those alone.
        func isHidden(among hidden: [Int]) -> Bool {
            !places.isEmpty && places.allSatisfy(hidden.contains)
        }
    }

    /// A pronunciation that a meaning lost.
    private struct LostSound {
        /// The meaning's place.
        let place: Int

        /// The pronunciation.
        let ipa: String

        /// The one in its place, if any.
        let right: String?

        /// Reads a change: nil for one that is not of a pronunciation found wrong.
        ///
        /// - Parameter change: The change.
        init?(_ change: ReviewChange) {
            switch change {
            case .removal(let meaning, let wrong):
                (place, ipa, right) = (meaning, wrong, nil)

            case .replacement(let meaning, let wrong, let other):
                (place, ipa, right) = (meaning, wrong, other)

            default:
                return nil
            }
        }
    }

    /// The entries as they become, in `sort` order.
    private var placed: [Placed]

    /// How a meaning is written that is added or gets another kind.
    private let capitals: MeaningCapitals

    /// The changes that were made, in order.
    internal private(set) var made: [ReviewChange] = []

    /// The changes that were not, since they would make two entries alike (REQ-ENT-2), leave the
    /// spelling without an entry, or break a rule of an entry.
    internal private(set) var unmade: [ReviewChange] = []

    /// The entries.
    internal var entries: [Entry] { placed.map(\.entry) }

    /// Whether a meaning was added, as an entry or to one that said nothing.
    internal var hasAddition: Bool {
        made.contains { change in
            if case .addition = change { true } else { false }
        }
    }

    /// Begins with a spelling's entries.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ordinaryWords: The merge keys of the headwords that Wiktionary has in small letters.
    internal init(_ spelling: ReviewSpelling, ordinaryWords: Set<ExactText>) {
        placed = zip(spelling.group.entries, spelling.group.places).map { entry, place in
            Placed(entry: entry, places: [place])
        }
        capitals = MeaningCapitals(spelling, ordinaryWords: ordinaryWords)
    }

    /// Whether two entries are one but for their descriptions and their sounds.
    ///
    /// - Parameters:
    ///   - one: One entry.
    ///   - other: The other.
    /// - Returns: False for the uses of a split word.
    private static func isAlike(_ one: Entry, _ other: Entry) -> Bool {
        one.kind == other.kind && ExactText(one.spelling) == ExactText(other.spelling)
            && ExactText(one.tellingContext) == ExactText(other.tellingContext)
            && one.sense.isEmpty && other.sense.isEmpty
    }

    /// Whether two such entries are of the same thing (D-458).
    ///
    /// - Parameters:
    ///   - fixed: The one that a fix made like the other.
    ///   - known: The other.
    ///   - isNew: Whether the fix gave the description.
    /// - Returns: False where each has a description of its own, unless they are first said the
    ///   same and the fix changed only the kind: *Toledo* is a city in Spain and other places.
    private static func isSameThing(_ fixed: Entry, _ known: Entry, isNew: Bool) -> Bool {
        guard fixed.isToldByDetail, let detail = fixed.detail, let other = known.detail,
            detail != other
        else {
            return true
        }
        let sound = known.firstSound?.americanIPA?.text
        return !isNew && sound.map { fixed.firstSound?.isSound($0) == true } == true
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
            if attempt({ $0.apply(change) }) {
                made.append(change)
            } else {
                unmade.append(change)
            }
        }
    }

    /// Makes the changes of a pronunciation in the entries that no card shows too (REQ-REV-15).
    ///
    /// Such an entry repeats one of its kind that is shown, so a sound left out there would come
    /// back on a card of its own: *vs* was still said as the *v.s.* beside it. An entry with no
    /// other sound takes the first that the meaning has now.
    ///
    /// - Parameter hidden: The places of the entries that no card shows.
    internal mutating func changeHidden(at hidden: [Int]) {
        for lost in made.compactMap(LostSound.init) {
            guard let own = index(of: lost.place).map({ placed[$0].entry }) else {
                continue
            }
            for twin in hidden {
                // One that a fix joined to an entry that is shown is changed with it.
                guard let index = index(of: twin), placed[index].isHidden(among: hidden),
                    placed[index].entry.kind == own.kind
                else {
                    continue
                }
                _ = attempt { application in
                    application.revise(at: twin) { entry in
                        try entry.without(
                            lost.ipa, orElse: lost.right ?? own.firstSound?.ipa, of: own)
                    }
                }
            }
        }
    }

    /// Puts the plain word or name before its examples (REQ-IDX-3, D-452), as the merge does, where
    /// a meaning that was added would stand behind them.
    internal mutating func putGeneralFirst() {
        let every = placed
        for (place, index) in GeneralFirst.moves(in: entries) {
            placed[place] = every[index]
        }
    }

    /// How a meaning is spelled now.
    ///
    /// - Parameter place: Its place in the group's own order.
    /// - Returns: The spelling, or nil when it was left out.
    internal func spelling(at place: Int) -> String? {
        index(of: place).map { placed[$0].entry.spelling }
    }

    /// Makes a change unless it cannot be made or would make two entries alike (REQ-ENT-2).
    ///
    /// - Parameter change: What makes it, giving false when it cannot be made.
    /// - Returns: Whether it was made.
    private mutating func attempt(_ change: (inout Self) -> Bool) -> Bool {
        var next = self
        guard change(&next),
            (try? Merger.checkDistinct(next.entries, isReviewed: true)) != nil
        else {
            return false
        }
        self = next
        return true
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
                try entry.with(detail: SpellingRules.unquoted(text), isDetailFromAI: false)
            }

        case .fix(let fix) where fix.isGone:
            guard placed.count > 1, let index = index(of: fix.meaning) else {
                return false
            }
            placed.remove(at: index)
            return true

        case .fix(let fix):
            return self.fix(fix)

        case .order(let places):
            return order(places)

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
        placed.firstIndex { $0.places.contains(place) }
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

    /// Puts the meanings that an answer names first.
    ///
    /// - Parameter places: Their places in the group's own order.
    /// - Returns: False when none of them is left.
    private mutating func order(_ places: [Int]) -> Bool {
        var named: [Int] = []
        for index in places.compactMap(index(of:)) where !named.contains(index) {
            named.append(index)
        }
        let rest = placed.indices.filter { !named.contains($0) }
        placed = (named + rest).map { placed[$0] }
        return !named.isEmpty
    }

    /// Puts right what an entry is, and joins it to one that is of the same thing then
    /// (REQ-ENT-2, D-458): the *Białystok* that was a word goes into the city.
    ///
    /// They stand where the first of them stood, its sounds first, and the description of the
    /// entry that had the kind already stays.
    ///
    /// - Parameter fix: The fix.
    /// - Returns: False when it would break a rule.
    private mutating func fix(_ fix: ReviewFix) -> Bool {
        guard let index = index(of: fix.meaning),
            let fixed = try? placed[index].entry.with(
                fix, spelled: capitals.spelling(of: placed[index].entry, fixedBy: fix))
        else {
            return false
        }
        placed[index].entry = fixed
        let twin = placed.indices.first { other in
            other != index && Self.isAlike(placed[other].entry, fixed)
        }
        guard let twin, Self.isSameThing(fixed, placed[twin].entry, isNew: fix.detail != nil) else {
            return true
        }
        let (first, last) = (min(index, twin), max(index, twin))
        let known = placed[twin].entry
        guard let joined = try? placed[first].entry.joined(with: placed[last].entry, known: known)
        else {
            return false
        }
        placed[first] = Placed(entry: joined, places: placed[first].places + placed[last].places)
        placed.remove(at: last)
        return true
    }

    /// Adds a meaning, whose pronunciation is the AI's (REQ-REV-12, REQ-GEN-7).
    ///
    /// An entry of its kind that says nothing, and is said nearly the same, is that very meaning
    /// (D-458): the word *nein*, NEEN in one list, becomes "no, in German" and is first said nīn.
    ///
    /// - Parameter addition: The meaning.
    /// - Returns: False when it would break a rule.
    private mutating func add(_ addition: ReviewAddition) -> Bool {
        guard let kind = EntryKind(code: addition.kind),
            let sound = try? Pronunciation.reviewers(addition.ipa)
        else {
            return false
        }
        let spelling = capitals.spelling(of: addition, kind: kind)
        let bare = placed.firstIndex { other in
            other.entry.kind == kind && other.entry.isBare(as: addition, spelled: spelling)
        }
        let entry: Entry?
        if let bare {
            let told = try? placed[bare].entry.leading(with: addition.ipa, orElse: sound)
            entry = try? told?.with(
                detail: addition.detail, isDetailFromAI: addition.detail != nil)
        } else {
            entry = try? Entry(
                spelling: spelling,
                kind: kind,
                pronunciations: [sound],
                context: addition.series ?? "",
                detail: addition.detail,
                isDetailFromAI: addition.detail != nil
            )
        }
        guard let entry else {
            return false
        }
        if let bare {
            placed[bare].entry = entry
        } else {
            placed.append(Placed(entry: entry, places: []))
        }
        return true
    }
}
