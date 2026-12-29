import PronounceKit

/// The order of the entries (REQ-IDX-3).
extension Merger {
    /// How near a context is to the spelling itself, nearest first (REQ-IDX-3, D-420).
    private enum Nearness: Int {
        /// No context, or the spelling itself: *Albany*.
        case same = 0

        /// The spelling and its region: *Albany, New York*.
        case inRegion = 1

        /// Anything else: *Albany County, New York*.
        case other = 2
    }

    /// An entry with what places it.
    private struct Placed {
        /// The entry.
        let entry: Entry

        /// Its place among those of its kind's place (REQ-IDX-3).
        let place: EntryPlace

        /// The place of its kind among its spelling's, 0 for the main kind.
        let rank: Int

        /// Whether it says no more than that it is a place, a brand, or another thing, where others
        /// of its kind may say which (D-427); never a person (REQ-IDX-3).
        let isBare: Bool

        /// Whether it is of the main kind and first said, nearly, as the spelling's main meaning
        /// is.
        let leads: Bool

        /// For a well-known person whom only the AI says, the Wikipedias with an article; nil for
        /// every other entry.
        let articles: Int?

        /// How near its context is to its spelling.
        let nearness: Nearness

        /// The place of its sense among its word's, 0 for a word that is not split (REQ-REV-4).
        let sensePlace: Int

        /// Whether it stands before another.
        ///
        /// - Parameter other: The other.
        /// - Returns: True when it does.
        func precedes(_ other: Self) -> Bool {
            if rank != other.rank {
                return rank < other.rank
            }
            if entry.kind == .person, other.entry.kind == .person, articles != other.articles {
                // D-525: the text index gives these last, the best known first.
                return other.articles.map { $0 < articles ?? .max } ?? false
            }
            if !place.hasSameSpelling(as: other.place) {
                return place.precedes(other.place)
            }
            if sensePlace != other.sensePlace {
                return sensePlace < other.sensePlace
            }
            if isBare != other.isBare {
                return other.isBare
            }
            if leads != other.leads {
                return leads
            }
            return nearness == other.nearness
                ? place.precedes(other.place) : nearness.rawValue < other.nearness.rawValue
        }
    }

    /// How near an entry's context is to its spelling.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The nearness.
    private static func nearness(of entry: Entry) -> Nearness {
        let context = SpellingKeys.mergeKey(entry.context)
        let spelling = SpellingKeys.mergeKey(entry.spelling)
        if entry.isPlain || context == spelling {
            return .same
        }
        return context.hasPrefix(spelling + PipelineConstants.regionSeparator) ? .inRegion : .other
    }

    /// Whether an entry is named after what the spelling names, and so comes after the others:
    /// an article that stands apart, a `word` or a `name` with a context (D-415), or a numbered
    /// body in the sky, *956 Elisa* (D-426).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    private static func isNamedAfter(_ entry: Entry) -> Bool {
        guard entry.kind.allowsContext else {
            return !entry.context.isEmpty
        }
        let parts = entry.context.split(separator: " ", maxSplits: 1)
        return entry.kind == .science && parts.count > 1 && parts[0].allSatisfy(\.isNumber)
            && SpellingKeys.mergeKey(String(parts[1])) == SpellingKeys.mergeKey(entry.spelling)
    }

    /// Fails when two entries share a kind, a spelling, a context, a sense, and a first
    /// pronunciation (REQ-ENT-2, D-207).
    ///
    /// Such entries would be one to a reader and would have no order between them, so the
    /// build fails with the spelling instead of writing them.
    ///
    /// Of what the review makes, two things of one kind may also differ in what is said of them
    /// alone (D-458): *Zion*, a hill in Jerusalem and a national park.
    ///
    /// - Parameters:
    ///   - entries: The entries, in any order.
    ///   - isReviewed: Whether the review has made them.
    /// - Throws: `PipelineError.mergeFailed` for the first that another before it equals.
    internal static func checkDistinct(_ entries: [Entry], isReviewed: Bool)
        throws(PipelineError)
    {
        var seen: Set<[ExactText]> = []
        for entry in entries {
            // REQ-ENT-2: a word's entries differ in their senses, or else in how they begin.
            let sense = PronunciationTag.text(of: entry.sense)
            let first = sense == nil ? "" : entry.pronunciations.first?.ipa ?? ""
            let told = isReviewed && entry.isToldByDetail ? entry.detail ?? "" : ""
            let texts = [entry.kind.code, entry.spelling, entry.context, sense ?? "", first, told]
                .map(ExactText.init)
            guard seen.insert(texts).inserted else {
                throw .mergeFailed(
                    spelling: entry.spelling,
                    reason: "two \(entry.kind.code) entries have this spelling and the context "
                        + "\"\(entry.context)\" (REQ-ENT-2, D-207)")
            }
        }
    }

    /// The entries in `sort` order: by the place of their kind among their spelling's, the main
    /// one first, then by kind and spelling; then a word's senses in the review's order
    /// (REQ-REV-4); then those that say what they are before a plain one that does not (D-427);
    /// then those first said as the spelling's main meaning is, but for weak vowels; then those
    /// whose context is the spelling, or the spelling and its region, and the rest, by context;
    /// the US places among them by population (REQ-IDX-3, D-362, D-399, D-420).
    ///
    /// What is named after the spelling comes after all others: *Nice* is a city before it is the
    /// Nice biscuit (`isNamedAfter(_:)`). And on each card the plain word or name comes before the
    /// people and the characters who have it (`GeneralFirst`, D-452).
    ///
    /// - Parameter outcome: The entries with the order of each spelling's kinds.
    /// - Returns: The entries.
    /// - Throws: `PipelineError.mergeFailed` for two entries that share a kind, a spelling, and
    ///   a context.
    internal func sorted(_ outcome: CategoryOutcome) throws(PipelineError) -> [Entry] {
        try Self.checkDistinct(outcome.drafts.map(\.entry), isReviewed: false)
        let places = EntryPlace.places(of: outcome.drafts)
        let placed = zip(outcome.drafts, places).map { draft, place in
            let entry = draft.entry
            let rank = Self.isNamedAfter(entry) ? Int.max : outcome.rank(of: draft.entryID)
            let main = outcome.mainSounds[ExactText(draft.entryID.mergeKey)]
            let isMainSound = main.map { draft.sounds.first?.isNearlySame(as: $0) == true } ?? false
            return Placed(
                entry: entry,
                place: place,
                rank: rank,
                isBare: entry.isBare && entry.kind != .person,
                leads: rank == 0 && isMainSound,
                articles: evidence.isKnownPerson(entry) ? fame.articles(about: entry) : nil,
                nearness: Self.nearness(of: entry),
                sensePlace: draft.review?.place ?? 0
            )
        }
        .sorted { $0.precedes($1) }
        var entries = placed.map(\.entry)
        Self.orderPlacesByPopulation(
            &entries, leading: placed.map(\.leads), populations: placePopulations)
        // D-452: last, among the entries that share a card.
        GeneralFirst.apply(to: &entries)
        return entries
    }
}
