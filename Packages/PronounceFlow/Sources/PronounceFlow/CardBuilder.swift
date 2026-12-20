import PronounceKit
import PronounceStore

/// Turns the entries of a result into cards (REQ-UI-9 to REQ-UI-12).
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

    /// Whether a word and a name share a card: the same spelling apart from capitals, and the
    /// same pronunciations, as many, each with the same IPA, language, label, and note (D-125).
    ///
    /// - Parameters:
    ///   - word: An entry that must be a `word`.
    ///   - name: An entry that must be a `name`.
    /// - Returns: True when they share a card.
    internal static func shareCard(word: Entry, name: Entry) -> Bool {
        guard word.kind == .word, name.kind == .name,
            SpellingKeys.sameIgnoringCase(word.spelling, name.spelling),
            word.pronunciations.count == name.pronunciations.count
        else {
            return false
        }
        return zip(word.pronunciations, name.pronunciations).allSatisfy { lhs, rhs in
            lhs.ipa == rhs.ipa && lhs.language == rhs.language && lhs.label == rhs.label
                && lhs.note == rhs.note
        }
    }

    /// The cards for a result's entries, in their order.
    ///
    /// A `word` takes into its card the first `name` after it that shares a card with it, and
    /// that name has no card of its own (D-125).
    ///
    /// - Parameter entries: The entries, in the lookup's order (REQ-FLOW-4).
    /// - Returns: The cards.
    public func cards(for entries: [Entry]) -> [EntryCard] {
        var taken: Set<Int> = []
        var cards: [EntryCard] = []
        for index in entries.indices where !taken.contains(index) {
            let entry = entries[index]
            let partner = entries.indices.first { other in
                other > index && !taken.contains(other)
                    && Self.shareCard(word: entry, name: entries[other])
            }
            if let partner {
                taken.insert(partner)
                cards.append(sharedCard(position: cards.count, word: entry, name: entries[partner]))
            } else {
                cards.append(card(position: cards.count, entry: entry))
            }
        }
        return cards
    }

    /// The card of one entry.
    ///
    /// - Parameters:
    ///   - position: The card's place.
    ///   - entry: The entry.
    /// - Returns: The card.
    private func card(position: Int, entry: Entry) -> EntryCard {
        EntryCard(
            position: position,
            spelling: entry.spelling,
            kinds: [entry.kind],
            context: entry.context,
            detail: entry.detail,
            pronunciations: entry.pronunciations.map { pronunciation(for: [$0]) },
            builtFrom: WordForms.builtFrom(entry),
            entries: [entry]
        )
    }

    /// The card a word and a name share: the name's spelling and detail, both kinds, and on each
    /// pronunciation the sources of both (D-125).
    ///
    /// - Parameters:
    ///   - position: The card's place.
    ///   - word: The word.
    ///   - name: The name.
    /// - Returns: The card.
    private func sharedCard(position: Int, word: Entry, name: Entry) -> EntryCard {
        EntryCard(
            position: position,
            spelling: name.spelling,
            kinds: [word.kind, name.kind],
            context: name.context,
            detail: name.detail,
            pronunciations: zip(word.pronunciations, name.pronunciations).map { pair in
                pronunciation(for: [pair.0, pair.1])
            },
            entries: [word, name]
        )
    }

    /// One card pronunciation, made from one pronunciation or from the same pronunciation of a
    /// word and a name, whose sources and references are joined.
    ///
    /// - Parameter forms: The pronunciation, then any the card joins to it.
    /// - Returns: The card's pronunciation.
    private func pronunciation(for forms: [Pronunciation]) -> CardPronunciation {
        let first = forms[0]
        var sources: [SourceCode] = []
        for source in forms.flatMap(\.sources) where !sources.contains(source) {
            sources.append(source)
        }
        // P-SRC's rank order; sources with no rank, the engines, keep their order, P-FB-3's
        // (D-267).
        let firstSeen = sources
        sources.sort { lhs, rhs in
            (ranks[lhs] ?? Int.max, firstSeen.firstIndex(of: lhs) ?? 0)
                < (ranks[rhs] ?? Int.max, firstSeen.firstIndex(of: rhs) ?? 0)
        }
        let references = Array(Set(forms.flatMap(\.references))).sorted()
        var flags: [PronunciationFlag] = []
        // REQ-UI-12: a weak answer is flagged, an original-language one that nobody reviewed
        // included (D-320); the override list's answer is checked (D-126).
        let unreviewedOriginal = !first.language.isAmericanEnglish && !first.reviewed
        if first.label == .aiAnswer || first.label == .guess || unreviewedOriginal {
            flags.append(.mayBeWrong)
        }
        // D-248: nobody checked a form the lookup built, so it is never marked checked.
        if sources.contains(.override), first.label != .derived {
            flags.append(.checked)
        }
        let american = first.language.isAmericanEnglish
        return CardPronunciation(
            label: first.label,
            ipa: first.ipa,
            // REQ-UI-11: only American English has a respelling and a note.
            respelling: first.americanIPA.map(RespellingConverter.respell),
            // REQ-SPK-3: the speech form is made from this when it is spoken, never stored.
            americanIPA: first.americanIPA,
            language: first.language,
            note: american ? first.note : nil,
            sources: sources,
            // D-259: an engine is named in words; it is no source of the dictionary.
            sourceNames: sources.map(name(of:)),
            references: references,
            flags: flags
        )
    }

    /// A source's name: the dictionary's name for it, else an engine's (D-259), else its code.
    ///
    /// - Parameter source: The source.
    /// - Returns: The name.
    private func name(of source: SourceCode) -> String {
        names[source] ?? DisplayTexts.engineName(of: source) ?? source.rawValue
    }
}
