import PronounceKit
import PronounceStore

/// Turns the entries of a result into cards, one for each distinct sound of a spelling
/// (REQ-UI-9 to REQ-UI-13, D-396).
public struct CardBuilder: Sendable {
    /// Each source's place in rank order (P-SRC).
    private let ranks: [SourceCode: Int]

    /// Each source's name, from the dictionary's `source` table (REQ-READ-4).
    private let names: [SourceCode: String]

    /// Makes a builder for a dictionary's sources.
    ///
    /// - Parameter sources: Every source, in rank order.
    public init(sources: [DictionarySource]) {
        var rankOf: [SourceCode: Int] = [:]
        var nameOf: [SourceCode: String] = [:]
        for source in sources {
            rankOf[source.code] = source.rank
            nameOf[source.code] = source.name
        }
        ranks = rankOf
        names = nameOf
    }

    /// Values in their order, each once.
    ///
    /// - Parameter values: The values.
    /// - Returns: The first of each.
    private static func distinct<Value: Hashable>(_ values: [Value]) -> [Value] {
        var seen: Set<Value> = []
        return values.filter { seen.insert($0).inserted }
    }

    /// The cards for a result's entries: one for each distinct sound of a spelling (REQ-UI-9,
    /// D-396).
    ///
    /// The cards stand in the order of the first entry, in REQ-FLOW-4's order for the text,
    /// whose first pronunciation they hold; within a card the entries keep the order given. A
    /// card that names nothing an earlier one does not joins that one (D-412).
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - text: The text whose spelling places the cards: the query, or its correction.
    /// - Returns: The cards.
    public func cards(for entries: [Entry], typed text: String) -> [EntryCard] {
        var places = Array(repeating: entries.count, count: entries.count)
        for (place, index) in ExactLookup.order(of: entries, typed: text).enumerated() {
            places[index] = place
        }
        let shares = CardShare.shares(of: entries).map { share in
            (share: share, place: share.owners.map { places[$0] }.min() ?? entries.count)
        }
        let ordered = shares.sorted { $0.place < $1.place }.map(\.share)
        return CardShare.joined(ordered).enumerated().compactMap { position, share in
            card(position: position, entries: share.entries(of: entries))
        }
    }

    /// The card of a favorite's copy (REQ-USR-2).
    ///
    /// - Parameter entries: The copy's entries, as `EntryCard.entries` gave them.
    /// - Returns: The card, the same one the copy was made of; nil for no entry.
    internal func card(ofCopy entries: [Entry]) -> EntryCard? {
        cards(for: entries, typed: entries.first?.spelling ?? "").first
    }

    /// The card of some entries that share a sound (REQ-UI-10, REQ-UI-11).
    ///
    /// - Parameters:
    ///   - position: The card's place.
    ///   - entries: The entries, in `sort` order, each with only the pronunciations the card
    ///     shows.
    /// - Returns: The card; nil for no entry.
    private func card(position: Int, entries: [Entry]) -> EntryCard? {
        // REQ-UI-10: the first entry in `sort` order is of the spelling's main kind.
        guard let main = entries.first else {
            return nil
        }
        let sounds = SoundForms.sounds(of: entries)
        let builtFrom = WordForms.builtFrom(main)
        let meanings = entries.map { entry in
            CardMeaning(
                kind: entry.kind,
                context: entry.context,
                contextIsSpelling: SpellingKeys.mergeKey(entry.context)
                    == SpellingKeys.mergeKey(entry.spelling),
                // REQ-UI-15: a built card names its base or parts in a line of its own.
                detail: builtFrom.isEmpty ? entry.detail : nil,
                isDetailFromAI: entry.isDetailFromAI,
                lostLabel: SoundForms.labelLost(by: entry, in: sounds)
            )
        }
        return EntryCard(
            position: position,
            spelling: main.spelling,
            names: KindMeanings.grouped(meanings),
            pronunciations: sounds.map(pronunciation(of:)),
            builtFrom: builtFrom,
            entries: entries
        )
    }

    /// One pronunciation of a card, joined from the forms its entries give: the text most of
    /// their sources give, all their sources and references, and each note once (REQ-UI-11).
    ///
    /// - Parameter sound: The forms and the label.
    /// - Returns: The card's pronunciation.
    private func pronunciation(of sound: SoundForms) -> CardPronunciation {
        let shown = mostGiven(of: sound.forms)
        let sources = ranked(Self.distinct(sound.forms.flatMap(\.sources)))
        return CardPronunciation(
            label: sound.label,
            ipa: shown.ipa,
            // REQ-UI-11: only American English has a respelling and a note.
            respelling: shown.americanIPA.map(RespellingConverter.respell),
            // REQ-SPK-3: the speech form is made from this when it is spoken, never stored.
            americanIPA: shown.americanIPA,
            language: shown.language,
            note: shown.language.isAmericanEnglish ? note(of: sound.forms) : nil,
            sources: sources,
            // D-259: an engine is named in words; it is no source of the dictionary.
            sourceNames: sources.map(name(of:)),
            // REQ-UI-13: in the order of the meanings, so the first article is that of the
            // first meaning that has one.
            references: Self.distinct(sound.forms.flatMap(\.references)),
            flags: flags(of: sound, sources: sources)
        )
    }

    /// The marks of a pronunciation (REQ-UI-12).
    ///
    /// - Parameters:
    ///   - sound: The forms and the label.
    ///   - sources: The sources of every form.
    /// - Returns: The marks.
    private func flags(of sound: SoundForms, sources: [SourceCode]) -> [PronunciationFlag] {
        var flags: [PronunciationFlag] = []
        // A weak answer is flagged, an original-language one that nobody reviewed included
        // (D-320); a sound that another entry's source gives is not weak (REQ-UI-11).
        let isWeak = sound.forms.allSatisfy { form in
            form.language.isAmericanEnglish
                ? form.label == .aiAnswer || form.label == .guess : !form.reviewed
        }
        if isWeak {
            flags.append(.mayBeWrong)
        }
        // D-126: the override list's answer is checked. D-248: nobody checked a form the lookup
        // built, so it is never marked checked.
        if sources.contains(.override), sound.label != .derived {
            flags.append(.checked)
        }
        return flags
    }

    /// The form a card shows of a sound: the text that the most sources give, each counted once;
    /// of texts that as many give, the one from the highest-ranked source, then the first in
    /// code-point order (REQ-UI-11).
    ///
    /// - Parameter forms: The sound's forms, at least one.
    /// - Returns: The first form with that text.
    private func mostGiven(of forms: [Pronunciation]) -> Pronunciation {
        let texts = Dictionary(grouping: forms, by: \.ipa).map { text, forms in
            let sources = Set(forms.flatMap(\.sources))
            let rank = sources.map { ranks[$0] ?? Int.max }.min() ?? Int.max
            return (text: text, order: (-sources.count, rank))
        }
        let best = texts.min { lhs, rhs in
            lhs.order == rhs.order
                ? lhs.text.unicodeScalars.lexicographicallyPrecedes(rhs.text.unicodeScalars)
                : lhs.order < rhs.order
        }
        return forms.first { $0.ipa == best?.text } ?? forms[0]
    }

    /// The notes of a sound's forms, each once and none that only ends another, with semicolons
    /// between them (REQ-UI-11).
    ///
    /// - Parameter forms: The forms.
    /// - Returns: The note, or nil when no form has one.
    private func note(of forms: [Pronunciation]) -> String? {
        let notes = Self.distinct(forms.compactMap(\.note))
        // A note that ends another adds nothing: "fish" beside "noun: fish".
        let telling = notes.filter { note in
            !notes.contains { $0 != note && $0.hasSuffix(note) }
        }
        return telling.isEmpty ? nil : DisplayTexts.joinedBySemicolons(telling)
    }

    /// Sources in P-SRC's rank order; those with no rank, the engines, keep their order, P-FB-3's
    /// (D-267), after the others.
    ///
    /// - Parameter sources: The sources, each once.
    /// - Returns: The sources, in order.
    private func ranked(_ sources: [SourceCode]) -> [SourceCode] {
        let placed = sources.enumerated().sorted { lhs, rhs in
            (ranks[lhs.element] ?? Int.max, lhs.offset)
                < (ranks[rhs.element] ?? Int.max, rhs.offset)
        }
        return placed.map(\.element)
    }

    /// A source's name: the dictionary's name for it, else an engine's (D-259), else its code.
    ///
    /// - Parameter source: The source.
    /// - Returns: The name.
    private func name(of source: SourceCode) -> String {
        names[source] ?? DisplayTexts.engineName(of: source) ?? source.rawValue
    }
}
