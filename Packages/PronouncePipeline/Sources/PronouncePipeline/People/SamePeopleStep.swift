import PronounceKit

/// Gives a person whom the app has under two spellings one card (REQ-MRG-15, D-523).
///
/// It comes after the review, whose answers know an entry by its spelling. *Sergei Lavrov*, whom
/// Voice of America says, becomes *Sergey Lavrov*, as Wikidata has him, with the guide's sound
/// alone, Wikidata's description, and the native form that the AI gives; the guide's spelling finds
/// him still.
internal struct SamePeopleStep {
    /// What the step made.
    internal struct Outcome {
        /// The entries, in `sort` order.
        internal let entries: [Entry]

        /// The further spellings that find an entry, by its place.
        internal var further: [Int: [String]]

        /// The title of the article about a person whom Wikidata names otherwise, by the entry's
        /// place: a name as well known as its own (REQ-MRG-16).
        internal var titles: [Int: String] = [:]

        /// The search keys that an entry does not get from its context, by its place, since the
        /// whole name has an entry that says more (REQ-MRG-16).
        internal var covered: [Int: Set<String>] = [:]
    }

    /// The table.
    internal let people: SamePeople

    /// Wikidata's facts about the people of the table, by name.
    internal let facts: [ExactText: KnownPerson]

    /// The guide's sounds and the other languages' forms of one person's entries.
    ///
    /// - Parameters:
    ///   - guides: The entries of the guide's spellings, in the table's order.
    ///   - own: The entry of the AI's answer, if there is one.
    /// - Returns: The pronunciations, each sound once.
    private static func sounds(of guides: [Entry], and own: Entry?) -> [Pronunciation] {
        var american: [Pronunciation] = []
        for sound in guides.flatMap(\.pronunciations)
        where sound.language.isAmericanEnglish && sound.sources != [PipelineConstants.generated] {
            let isKnown = american.contains { other in
                sound.americanIPA.map { other.americanIPA?.isSameSound(as: $0) == true } ?? false
            }
            if !isKnown {
                american.append(sound)
            }
        }
        let native = (own.map { [$0] } ?? guides).flatMap(\.pronunciations)
            .filter { !$0.language.isAmericanEnglish }
        return american + native
    }

    /// Whether an entry is spelled with the letters of a name.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - name: The name.
    /// - Returns: False for *Lavrov*, whose context is the whole name.
    private static func names(_ entry: Entry, _ name: String) -> Bool {
        SpellingKeys.searchKey(entry.spelling) == SpellingKeys.searchKey(name)
    }

    /// The error of a row that names no entry.
    ///
    /// - Parameter row: The row.
    /// - Returns: The error.
    private static func missing(_ row: SamePeople.Row) -> PipelineError {
        .invalidRecord(
            file: PipelineConstants.samePeoplePath,
            line: row.line,
            reason: "the dictionary has no person \(row.known)")
    }

    /// Applies the table.
    ///
    /// - Parameter entries: The entries, in `sort` order, as the merge's last step leaves them.
    /// - Returns: The entries, with one for each person of a guide's row.
    /// - Throws: `PipelineError.invalidRecord` for a row that names no entry, and `.mergeFailed`
    ///   for an entry that breaks a rule.
    internal func apply(to entries: [Entry]) throws(PipelineError) -> Outcome {
        guard !people.rows.isEmpty else {
            return Outcome(entries: entries, further: [:])
        }
        let wanted = Set(
            people.rows.flatMap { [$0.name, $0.known] }.map(SpellingKeys.searchKey))
        // The places of the persons whose whole name has a key of the table.
        var places: [String: [Int]] = [:]
        for (place, entry) in entries.enumerated() where entry.kind == .person {
            for key in Set([entry.spelling, entry.context].map(SpellingKeys.searchKey))
            where wanted.contains(key) {
                places[key, default: []].append(place)
            }
        }
        var changed: [Int: Entry] = [:]
        var removed: Set<Int> = []
        var further: [Int: [String]] = [:]
        let guided = Dictionary(grouping: people.rows.filter { $0.reason == .guided }, by: \.name)
        for (name, rows) in guided {
            var found: [Int] = []
            for row in rows {
                // Not the surname that a guide says of him alone.
                let whole = try self.places(of: row, in: places)
                    .filter { Self.names(entries[$0], row.known) }
                guard !whole.isEmpty else {
                    throw Self.missing(row)
                }
                found += whole
            }
            let own = places[SpellingKeys.searchKey(name), default: []]
                .filter { !found.contains($0) && Self.names(entries[$0], name) }
            guard let first = found.first else {
                continue
            }
            changed[first] = try joined(
                name, guides: found.map { entries[$0] }, own: own.first.map { entries[$0] })
            removed.formUnion(found.dropFirst() + own)
            further[first] = rows.map(\.known)
        }
        for row in people.rows where row.reason == .titled {
            for place in try self.places(of: row, in: places) {
                further[place, default: []].append(row.name)
            }
        }
        var kept: [Entry] = []
        var spellings: [Int: [String]] = [:]
        for (place, entry) in entries.enumerated() where !removed.contains(place) {
            spellings[kept.count] = further[place]
            kept.append(changed[place] ?? entry)
        }
        return Outcome(entries: kept, further: spellings)
    }

    /// The entries that a row's spelling of the app finds.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - places: The places of the persons, by search key.
    /// - Returns: Their places.
    /// - Throws: `PipelineError.invalidRecord` when there is none.
    private func places(of row: SamePeople.Row, in places: [String: [Int]])
        throws(PipelineError) -> [Int]
    {
        guard let found = places[SpellingKeys.searchKey(row.known)] else {
            throw Self.missing(row)
        }
        return found
    }

    /// One entry of the entries of one person.
    ///
    /// - Parameters:
    ///   - name: The name as Wikidata has it.
    ///   - guides: The entries of the guide's spellings.
    ///   - own: The entry of the AI's answer, if there is one.
    /// - Returns: The entry.
    /// - Throws: `PipelineError.mergeFailed` when it would break a rule.
    private func joined(_ name: String, guides: [Entry], own: Entry?) throws(PipelineError) -> Entry
    {
        let fact = facts[ExactText(name)]
        let about = fact.map(\.about) ?? ""
        do {
            return try Entry(
                spelling: name,
                kind: .person,
                pronunciations: try Entry.relabeled(Self.sounds(of: guides, and: own)),
                context: fact?.label ?? name,
                detail: about.isEmpty ? guides.first?.detail : about,
                isDetailFromAI: false
            )
        } catch {
            throw .mergeFailed(spelling: name, reason: "\(error)")
        }
    }
}
