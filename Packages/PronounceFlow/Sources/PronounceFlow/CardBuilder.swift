import PronounceKit
import PronounceStore

/// Turns the entries of a result into cards, one for each distinct sound of a spelling
/// (REQ-UI-9 to REQ-UI-13, D-396).
public struct CardBuilder: Sendable {
    /// Each source's place in rank order (P-SRC).
    private let ranks: [SourceCode: Int]

    /// Each source's name, from the dictionary's `source` table (REQ-READ-4).
    private let names: [SourceCode: String]

    /// Whether the cards are those that the review's accepted answers were asked about: a surname
    /// or given name goes on the card of a small word with its sound too, as before D-498, and a
    /// rare name spelled as the text comes before the others, as before D-521.
    private let isForReview: Bool

    /// Makes a builder for a dictionary's sources.
    ///
    /// - Parameters:
    ///   - sources: Every source, in rank order.
    ///   - isForReview: Whether to make the cards that the review's accepted answers were asked
    ///     about, by the rules before D-498 and D-521; the app's cards never are.
    public init(sources: [DictionarySource], isForReview: Bool = false) {
        self.isForReview = isForReview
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

    /// The entries without those that say no more than a kind another entry describes one of,
    /// when the rest give the same pronunciations (REQ-UI-9, D-428, D-465).
    ///
    /// The dictionaries' *Valdez*, vælˈdɛz, is a surname and "a place", but the place the result
    /// describes is Valdez, Alaska, vælˈdiz. The rest must have every source of a pronunciation
    /// too, so that no card loses one (REQ-UI-12).
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The entries that say something.
    private static func telling(_ entries: [Entry]) -> [Entry] {
        entries.filter { entry in
            guard entry.isBare else {
                return true
            }
            let others = entries.filter { other in
                !other.isBare
                    && SpellingKeys.cardKey(other.spelling)
                        == SpellingKeys.cardKey(entry.spelling)
            }
            let isGiven = entry.pronunciations.allSatisfy { pronunciation in
                others.contains { other in
                    other.pronunciations.contains { given in
                        given.ipa == pronunciation.ipa && given.language == pronunciation.language
                            && given.written == pronunciation.written
                            && Set(given.sources).isSuperset(of: pronunciation.sources)
                    }
                }
            }
            return !isGiven || !others.contains { $0.kind == entry.kind }
        }
    }

    /// What names the meanings a sound that is not the card's own belongs to (REQ-UI-11).
    ///
    /// They are those that give it its label `local` or `self`, with the label (D-422), or, when
    /// the card's first meaning is not said so, those that are. A meaning that says nothing but its
    /// kind is named only when no other is.
    ///
    /// - Parameters:
    ///   - sound: The sound.
    ///   - entries: The card's entries.
    ///   - meanings: The meaning of each entry.
    /// - Returns: The names, each once, at most P-CAT-7; none for a sound of the first meaning.
    private static func whose(_ sound: SoundForms, entries: [Entry], meanings: [CardMeaning])
        -> [String]
    {
        let givers = zip(entries, meanings).filter { sound.isLocalOrOwn(by: $0.0) }
        if !givers.isEmpty {
            return names(of: givers.map(\.1), labeled: sound.label)
        }
        let speakers = zip(entries, meanings).filter { entry, _ in
            entry.pronunciations.contains(where: sound.forms.contains)
        }
        guard entries.first.map({ $0 == speakers.first?.0 }) == false else {
            return []
        }
        return Array(
            names(of: speakers.map(\.1), labeled: nil).prefix(FlowConstants.meaningsShown))
    }

    /// The names of some meanings beside a sound, each once, without those that are only a kind
    /// when others are more: *Salina* səˈlinə is the "surname and given name", and "Place" beside
    /// it would say nothing (REQ-UI-11).
    ///
    /// - Parameters:
    ///   - meanings: The meanings.
    ///   - label: The label `local` or `self` they give the sound, if any.
    /// - Returns: The names.
    private static func names(of meanings: [CardMeaning], labeled label: PronunciationLabel?)
        -> [String]
    {
        let telling = meanings.filter { !$0.isOnlyKind || !$0.sense.isEmpty }
        return distinct(
            (telling.isEmpty ? meanings : telling)
                .map { DisplayTexts.name(of: $0, labeled: label) })
    }

    /// The part in parentheses of an entry's context when the rest is its spelling, as Wikipedia
    /// tells apart the articles of one title (REQ-UI-10).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The part, such as "drink" of "Mate (drink)"; nil for any other context.
    private static func qualifier(of entry: Entry) -> String? {
        let context = entry.context
        guard context.last == ")", let open = context.lastIndex(of: "("), open > context.startIndex
        else {
            return nil
        }
        let space = context.index(before: open)
        let part = context[context.index(after: open)...].dropLast()
        guard context[space] == " ", !part.isEmpty,
            SpellingKeys.mergeKey(String(context[..<space]))
                == SpellingKeys.mergeKey(entry.spelling)
        else {
            return nil
        }
        return String(part)
    }

    /// Whether an American English form rests on an AI's answer alone: the answer itself, a guess,
    /// or a form that the lookup built with one (D-535).
    ///
    /// - Parameter form: The form.
    /// - Returns: True when it does.
    private static func isWeak(_ form: Pronunciation) -> Bool {
        switch form.label {
        case .aiAnswer, .guess:
            true

        case .derived, .derivedMain:
            !form.reviewed

        default:
            false
        }
    }

    /// An entry's spelling when a card shows it with other capitals (REQ-UI-10, D-530).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - spelling: The card's spelling.
    /// - Returns: "Route" for the surname on the card of *route*; nil for a `word`, and for a
    ///   spelling that is the card's or differs in more than capitals.
    private static func ownSpelling(of entry: Entry, beside spelling: String) -> String? {
        let isOther =
            entry.kind != .word && entry.spelling != spelling
            && entry.spelling.lowercased() == spelling.lowercased()
        return isOther ? entry.spelling : nil
    }

    /// The notes of a sound's forms, each once and none that only ends another, with semicolons
    /// between them (REQ-UI-11).
    ///
    /// - Parameter forms: The forms.
    /// - Returns: The note, or nil when there is nothing to say.
    private static func note(of forms: [Pronunciation]) -> String? {
        let notes = distinct(forms.compactMap(\.note))
        // A note that ends another adds nothing: "fish" beside "noun: fish".
        let telling = notes.filter { note in
            !notes.contains { $0 != note && $0.hasSuffix(note) }
        }
        return telling.isEmpty ? nil : DisplayTexts.joinedBySemicolons(telling)
    }

    /// The cards for a result's entries: one for each distinct sound of a spelling (REQ-UI-9,
    /// D-396).
    ///
    /// The cards stand in the order of the first entry, in REQ-FLOW-4's order for the text,
    /// whose first pronunciation they hold; within a card the entries keep the order given. A
    /// card that would only repeat an earlier one joins it (D-412, D-428).
    ///
    /// - Parameters:
    ///   - found: The entries, in `sort` order.
    ///   - text: The text whose spelling places the cards: the query, or its correction.
    /// - Returns: The cards.
    public func cards(for found: [Entry], typed text: String) -> [EntryCard] {
        let entries = Self.telling(found)
        var places = Array(repeating: entries.count, count: entries.count)
        let order = EntryOrder.places(of: entries, typed: text, rareNamesLead: isForReview)
        for (place, index) in order.enumerated() {
            places[index] = place
        }
        let shares = CardShare.shares(of: entries, sharesNames: isForReview).map { share in
            (share: share, place: share.owners.map { places[$0] }.min() ?? entries.count)
        }
        let ordered = shares.sorted { $0.place < $1.place }.map(\.share)
        return CardShare.joined(ordered, of: entries).enumerated().compactMap { position, share in
            card(position: position, entries: share.entries(of: entries))
        }
    }

    /// The card of a favorite's copy (REQ-USR-2).
    ///
    /// The copy is one card already, so all of its entries are on it, whatever a result would do
    /// with them.
    ///
    /// - Parameter entries: The copy's entries, as `EntryCard.entries` gave them.
    /// - Returns: The card, the same one the copy was made of; nil for no entry.
    internal func card(ofCopy entries: [Entry]) -> EntryCard? {
        card(position: 0, entries: entries)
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
                qualifier: Self.qualifier(of: entry),
                // REQ-UI-15: a built card names its base or parts in a line of its own.
                detail: builtFrom.isEmpty ? entry.detail : nil,
                isDetailFromAI: entry.isDetailFromAI,
                sense: entry.sense,
                lostLabel: SoundForms.labelLost(by: entry, in: sounds),
                spelling: Self.ownSpelling(of: entry, beside: main.spelling)
            )
        }
        // D-431: a guess's `word` says nothing of what it is.
        let isOnlyGuess =
            main.kind == .word && main.context.isEmpty && entries.count == 1
            && main.pronunciations.allSatisfy { $0.label == .guess }
        let lines = isOnlyGuess ? [] : KindMeanings.grouped(meanings)
        let namesSeveral = lines.map(\.count).reduce(0, +) > 1
        return EntryCard(
            position: position,
            spelling: main.spelling,
            names: lines,
            pronunciations: sounds.enumerated().map { index, sound in
                pronunciation(
                    of: sound,
                    spelling: main.spelling,
                    whose: index > 0 && namesSeveral && !sound.label.isMain
                        ? Self.whose(sound, entries: entries, meanings: meanings) : [])
            },
            builtFrom: builtFrom,
            entries: entries
        )
    }

    /// One pronunciation of a card, joined from the forms its entries give: the text most of the
    /// first one's sources give, all their sources and references, and each note once
    /// (REQ-UI-11).
    ///
    /// - Parameters:
    ///   - sound: The forms and the label.
    ///   - spelling: The card's spelling, which a native form does not repeat.
    ///   - whose: What names the meanings it belongs to, if the card says so.
    /// - Returns: The card's pronunciation.
    private func pronunciation(of sound: SoundForms, spelling: String, whose: [String])
        -> CardPronunciation
    {
        let shown = mostGiven(of: sound.forms)
        let isAmerican = shown.language.isAmericanEnglish
        let sources = ranked(Self.distinct(sound.forms.flatMap(\.sources)))
        return CardPronunciation(
            label: sound.label,
            ipa: isAmerican
                ? shown.ipa : sound.forms.map(\.ipa).first { !$0.isEmpty } ?? "",
            // REQ-UI-11: only American English has a respelling and a note.
            respelling: shown.americanIPA.map(RespellingConverter.respell),
            // REQ-SPK-3: the speech form is made from this when it is spoken, never stored.
            americanIPA: shown.americanIPA,
            language: shown.language,
            note: shown.language.isAmericanEnglish ? Self.note(of: sound.forms) : nil,
            sources: sources,
            // D-259: an engine is named in words; it is no source of the dictionary.
            sourceNames: sources.map(name(of:)),
            // REQ-UI-13: in the order of the meanings, so the first article is that of the
            // first meaning that has one.
            references: Self.distinct(sound.forms.flatMap(\.references)),
            flags: flags(of: sound, sources: sources),
            whose: isAmerican ? whose : [],
            natives: isAmerican ? [] : NativeForm.forms(of: sound.forms, besides: spelling)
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
        // D-472: a native line is weak when one of its forms is, whoever gives the others.
        let isAmerican = sound.forms.allSatisfy(\.language.isAmericanEnglish)
        let isWeak =
            isAmerican
            ? sound.forms.allSatisfy(Self.isWeak)
            : sound.forms.contains { form in
                !sound.forms.contains { other in
                    other.reviewed && other.ipa == form.ipa && other.written == form.written
                }
            }
        if isWeak {
            flags.append(.mayBeWrong)
        }
        // D-126: the override list's answer is checked. D-248: nobody checked a form the lookup
        // built, so it is never marked checked.
        if sources.contains(.override), !sound.label.isDerived {
            flags.append(.checked)
        }
        return flags
    }

    /// The form a card shows of a sound: the text that the most sources give, each counted once;
    /// of texts that as many give, the one from the highest-ranked source, then the first in
    /// code-point order (REQ-UI-11).
    ///
    /// Only the texts that are one sound with the first form count, and not one that only reads the
    /// same (D-464): *the* shows its first entry's ðə, however many sources give ðʌ.
    ///
    /// - Parameter forms: The sound's forms, at least one.
    /// - Returns: The first form with that text.
    private func mostGiven(of forms: [Pronunciation]) -> Pronunciation {
        let keys = SameSoundKey.cardKeys(of: forms.compactMap(\.americanIPA))
        let key = { (form: Pronunciation) in form.americanIPA.flatMap { keys[$0] } }
        let first = key(forms[0])
        let same = forms.filter { key($0) == first }
        let texts = Dictionary(grouping: same, by: \.ipa).map { text, forms in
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
