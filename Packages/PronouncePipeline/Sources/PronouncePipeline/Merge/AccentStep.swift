import PronounceKit

/// Writes everyday words and names with the accents that English text gives them (REQ-MRG-8, D-508,
/// D-512): *café* and *Erdős* gain theirs, *Lopez* loses its own, and *naive* stays.
///
/// It is the last step that changes an entry. The review's answers know an entry by its exact
/// spelling, so before them it would cost *fiancé* its description.
internal struct AccentStep {
    /// An entry that has no context, by its kind and its spelling.
    private struct Known: Hashable {
        /// The kind.
        let kind: EntryKind

        /// The spelling, as exact text.
        let spelling: ExactText
    }

    /// The name lists, with how the word frequency list spells what it has.
    private let names: NameLists

    /// The spelling of every everyday word, in small letters.
    private let everyday: Set<String>

    /// The accented spellings of an entry's letters that its sources give, the native forms' too.
    private var given: [Known: Set<String>] = [:]

    /// Each name from which the merge took the accents before the review (D-455), with its own
    /// spelling and its American sounds before the review, by the plain spelling.
    private var stripped: [ExactText: (own: String, said: [Pronunciation])] = [:]

    /// The entries that got another spelling, in order.
    internal private(set) var changes: [AccentChange] = []

    /// How the first entry of each older spelling is spelled now.
    private var firstSpelling: [ExactText: String] = [:]

    /// How the word frequency list spells what it has.
    private var common: CommonSpellings { names.commonSpellings }

    /// Takes in what the sources write.
    ///
    /// - Parameters:
    ///   - drafts: The entries before the review, with their records.
    ///   - entries: The entries after it, whose words are the everyday ones.
    ///   - names: The name lists.
    internal init(drafts: [EntryDraft], entries: [Entry], names: NameLists) {
        self.names = names
        everyday = Set(
            entries.filter { $0.kind == .word && $0.isPlain }.map { $0.spelling.lowercased() })
        for draft in drafts
        where draft.entry.isPlain && [.word, .name].contains(draft.entry.kind) {
            let spelling = draft.entry.spelling
            let written = draft.units.map(\.spelling).filter { Self.isAccented($0, of: spelling) }
            if !written.isEmpty {
                let known = Known(kind: draft.entry.kind, spelling: ExactText(spelling))
                given[known, default: []].formUnion(written)
            }
            guard draft.entry.kind == .name, !Self.isWrittenPlain(draft, names: names) else {
                continue
            }
            let own = draft.ownSpelling
            if ExactText(own) != ExactText(spelling) {
                let said = draft.entry.pronunciations.filter(\.language.isAmericanEnglish)
                stripped[ExactText(spelling)] = (own: own, said: said)
            }
        }
    }

    /// Whether English text writes a name without the accents that a source gives it, whatever its
    /// letters spell: another source has it so, as *Phoebe* beside *Phœbe*; it is Chinese,
    /// Japanese, or Vietnamese, whose names lose them in English: *Hai*, *Koji*, *Loc*; or it is a
    /// common last name in the United States: *Begum* (P-MRG-4, D-512).
    ///
    /// - Parameters:
    ///   - draft: The name with its records.
    ///   - names: The name lists.
    /// - Returns: False for the Polish *Wąs*.
    private static func isWrittenPlain(_ draft: EntryDraft, names: NameLists) -> Bool {
        let rank = names.ranks(of: draft.entry.spelling)?.surname
        return isOnly(PipelineConstants.plainInEnglish, draft.entry)
            || rank.map { $0 <= PipelineConstants.plainSurnameRank } == true
            || draft.units.contains { unit in
                !unit.isBehind && SpellingKeys.withoutAccents(unit.spelling) == unit.spelling
            }
    }

    /// Whether a name is of some languages alone, as far as Latin letters show: one of them has it,
    /// and no other writes it so.
    ///
    /// The Ukrainian Гай says nothing of the *Hǎi* it is beside.
    ///
    /// - Parameters:
    ///   - codes: The languages.
    ///   - entry: The name.
    /// - Returns: False for *Zé*, which is Portuguese too.
    private static func isOnly(_ codes: Set<String>, _ entry: Entry) -> Bool {
        let natives = entry.pronunciations.filter { !$0.language.isAmericanEnglish }
        let isOne = { (form: Pronunciation) in codes.contains(form.language.languageSubtag) }
        return natives.contains(where: isOne)
            && natives.allSatisfy { form in
                isOne(form) || form.written.map { !WritingScript.hasLatin($0.text) } == true
            }
    }

    /// Whether a text is another spelling with an accent somewhere.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - spelling: The other spelling.
    /// - Returns: True for *café* of *cafe*.
    private static func isAccented(_ text: String, of spelling: String) -> Bool {
        let plain = SpellingKeys.withoutAccents(text)
        return plain != text
            && plain.lowercased() == SpellingKeys.withoutAccents(spelling).lowercased()
    }

    /// The accented spellings of an entry's letters among its native forms.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The spellings, in the forms' order.
    private static func nativeSpellings(of entry: Entry) -> [String] {
        entry.pronunciations.compactMap { $0.written?.text }
            .filter { isAccented($0, of: entry.spelling) }
    }

    /// Whether another language writes an entry's plain spelling as its own.
    ///
    /// - Parameter entry: The entry, spelled without an accent.
    /// - Returns: True for the Spanish *estadio* and the Slovene *Nino*.
    private static func isPlainAbroad(_ entry: Entry) -> Bool {
        entry.pronunciations.contains { sound in
            !sound.language.isAmericanEnglish && sound.written == nil
                && WritingScript.scripts(of: sound.language).contains(WritingScript.latin)
        }
    }

    /// A Chinese name without the marks of its tones, which pinyin has and English does not:
    /// *Xiù* is *Xiu*, and *Lǚ* is *Lü*.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The spelling, or nil for a name of another language or one without such a mark.
    private static func withoutTones(_ entry: Entry) -> String? {
        guard isOnly([PipelineConstants.chineseLanguage], entry) else {
            return nil
        }
        let plain = SpellingKeys.withoutTones(entry.spelling)
        return ExactText(plain) != ExactText(entry.spelling) && PinyinReading(plain) != nil
            ? plain : nil
    }

    /// Whether a native form is another name's than the one that an entry is now spelled as: the
    /// Japanese 稲木 is *Inaki*, but no *Iñaki*, since only Latin letters write an ñ (D-521).
    ///
    /// - Parameters:
    ///   - written: The native form's spelling, if any.
    ///   - spelling: The entry's new spelling.
    /// - Returns: True when it is.
    private static func isAnotherName(_ written: NativeSpelling?, beside spelling: String) -> Bool {
        written.map { !WritingScript.hasLatin($0.text) } == true
            && spelling.lowercased().contains(PipelineConstants.letterOfLatinAlone)
    }

    /// An entry spelled otherwise: a native form that is now its own spelling has none of its own,
    /// and one that was says it.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - spelling: Its new spelling.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    private static func respelled(_ entry: Entry, as spelling: String) throws(EntryError) -> Entry {
        var sounds: [Pronunciation] = []
        for sound in entry.pronunciations {
            var written = sound.written
            if isAnotherName(written, beside: spelling) {
                continue
            }
            if let native = written, !native.isShown(beside: spelling) {
                written = nil
            } else if written == nil, !sound.language.isAmericanEnglish,
                SpellingKeys.withoutAccents(entry.spelling) != entry.spelling,
                WritingScript.scripts(of: sound.language).contains(WritingScript.latin)
            {
                written = NativeSpelling(entry.spelling)
            }
            let changed = try sound.with(written: written)
            let isTold = sounds.contains { other in
                other.language == changed.language && other.ipa == changed.ipa
                    && other.written == changed.written
            }
            if !isTold {
                sounds.append(changed)
            }
        }
        return try Entry(
            spelling: spelling,
            kind: entry.kind,
            pronunciations: sounds,
            context: entry.context,
            detail: entry.detail,
            isDetailFromAI: entry.isDetailFromAI,
            sense: entry.sense
        )
    }

    /// The spelling with accents that a name gets back, whose letters without them are an everyday
    /// word (D-512).
    ///
    /// A name that a United States name list has too, and that the reviewers say otherwise than the
    /// AI did, is an American one, and stays plain with their sound: *Akin* is AY-kin, not the
    /// Turkish *Akın*.
    ///
    /// - Parameter entry: The name, as the review leaves it.
    /// - Returns: The spelling, *Wąs* for *Was*, or nil when the name stays as it is.
    internal func ownSpelling(of entry: Entry) -> String? {
        guard entry.kind == .name, entry.isPlain, let name = stripped[ExactText(entry.spelling)],
            everyday.contains(entry.spelling.lowercased())
        else {
            return nil
        }
        let isSaidSo = name.said.first.map { said in
            entry.firstSound.map { $0.isSound(said.ipa) } == true
        }
        return isSaidSo == true || names.ranks(of: entry.spelling) == nil ? name.own : nil
    }

    /// Gives the entries their spellings.
    ///
    /// - Parameter entries: The entries, after every other step.
    /// - Returns: The entries, in the same order.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func apply(to entries: [Entry]) throws(PipelineError) -> [Entry] {
        let plain = entries.filter { $0.isPlain && [.word, .name].contains($0.kind) }
        let taken = Set(plain.map { Known(kind: $0.kind, spelling: ExactText($0.spelling)) })
        let uses = Dictionary(
            grouping: plain.filter { $0.kind == .word && !$0.sense.isEmpty }
        ) { word in
            ExactText(word.spelling)
        }
        var written: [Entry] = []
        written.reserveCapacity(entries.count)
        for entry in entries {
            let old = ExactText(entry.spelling)
            guard let change = change(of: entry, uses: uses),
                !taken.contains(Known(kind: entry.kind, spelling: ExactText(change.spelling)))
            else {
                written.append(entry)
                firstSpelling[old] = firstSpelling[old] ?? entry.spelling
                continue
            }
            firstSpelling[old] = firstSpelling[old] ?? change.spelling
            do {
                var spoken = entry
                if change.reason == .everydayWord, let own = stripped[ExactText(entry.spelling)] {
                    let natives = entry.pronunciations.filter { !$0.language.isAmericanEnglish }
                    spoken = try entry.with(
                        pronunciations: try Entry.relabeled(own.said + natives))
                }
                let changed = try Self.respelled(spoken, as: change.spelling)
                changes.append(change)
                written.append(changed)
            } catch {
                throw .mergeFailed(spelling: entry.spelling, reason: "\(error)")
            }
        }
        return written
    }

    /// The new spelling of the text that a suggestion shows, that of the first entry with the old
    /// one: *café*, and *Chávez*, though people are named Chavez, but *rose*, the flower, though
    /// its wine is *rosé* (REQ-IDX-4).
    ///
    /// - Parameter leading: The spelling of the meaning that the review puts first, by search key.
    /// - Returns: The same with today's spellings.
    internal func respelled(_ leading: [String: String]) -> [String: String] {
        leading.mapValues { firstSpelling[ExactText($0)] ?? $0 }
    }

    /// The change of an entry's spelling, if it has one.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - uses: The uses of each split word, by its spelling.
    /// - Returns: The change, or nil when the entry keeps its spelling.
    private func change(of entry: Entry, uses: [ExactText: [Entry]]) -> AccentChange? {
        guard entry.isPlain else {
            return nil
        }
        switch entry.kind {
        case .name:
            return changeOfName(entry)

        case .word where !SpellingForm.hasCapital(entry.spelling):
            return changeOfWord(entry, uses: uses[ExactText(entry.spelling)] ?? [])

        default:
            return nil
        }
    }

    /// The change of a name's spelling (D-512).
    ///
    /// - Parameter entry: The name.
    /// - Returns: The change, or nil when the name keeps its spelling.
    private func changeOfName(_ entry: Entry) -> AccentChange? {
        let spelling = entry.spelling
        let plain = SpellingKeys.withoutAccents(spelling)
        if let toneless = Self.withoutTones(entry) {
            return AccentChange(entry, as: toneless, since: .tones)
        }
        let untied = SpellingKeys.withoutTies(spelling)
        if untied != SpellingKeys.composed(spelling) {
            return AccentChange(entry, as: untied, since: .ties)
        }
        if everyday.contains(plain.lowercased()) {
            // The list counts the word, not the name: the Polish *Wąs* is no *was*.
            return ownSpelling(of: entry).map { AccentChange(entry, as: $0, since: .everydayWord) }
        }
        if plain != spelling {
            let isPlain =
                common.has(plain)
                && !common.has(spelling, beside: plain, within: PipelineConstants.accentMargin)
            return isPlain ? AccentChange(entry, as: plain, since: .rareAccent) : nil
        }
        return sourcedForm(of: entry).map { AccentChange(entry, as: $0, since: .sourced) }
    }

    /// The change of a word's spelling (D-508).
    ///
    /// - Parameters:
    ///   - entry: The word, spelled in small letters.
    ///   - uses: The uses of the word, when it is split.
    /// - Returns: The change, or nil when the word keeps its spelling.
    private func changeOfWord(_ entry: Entry, uses: [Entry]) -> AccentChange? {
        let spelling = entry.spelling
        guard SpellingKeys.withoutAccents(spelling) == spelling,
            !PipelineConstants.plainWords.contains(spelling)
        else {
            return nil
        }
        if uses.count > 1 {
            // *résumé* beside *resume*: the accent tells the two apart.
            let others = uses.filter { $0 != entry }
            guard let own = Self.nativeSpellings(of: entry).first,
                others.allSatisfy({ Self.nativeSpellings(of: $0).isEmpty })
            else {
                return nil
            }
            return AccentChange(entry, as: own, since: .splitWord)
        }
        if let sourced = sourcedForm(of: entry) {
            return AccentChange(entry, as: sourced, since: .sourced)
        }
        let forms = common.accentedForms(of: spelling)
        // Two accented spellings of like frequency leave open which is right.
        guard !Self.isPlainAbroad(entry), let form = forms.first,
            common.has(form, beside: spelling, within: 0),
            forms.dropFirst().allSatisfy({ other in
                !common.has(other, beside: form, within: PipelineConstants.accentMargin)
            })
        else {
            return nil
        }
        return AccentChange(entry, as: form, since: .frequent)
    }

    /// The accented spelling of an entry that a source or a native form gives and that English text
    /// writes at least a quarter as often as the plain one (P-MRG-4).
    ///
    /// A name that another language writes plain has to be half as frequent with it, since the two
    /// are two names then: *Nino* and *Niño*, *Helene* and *Hélène*.
    ///
    /// - Parameter entry: The entry, spelled without an accent.
    /// - Returns: The most frequent such spelling, as the source writes it, or nil.
    private func sourcedForm(of entry: Entry) -> String? {
        let known = Known(kind: entry.kind, spelling: ExactText(entry.spelling))
        let written =
            (given[known] ?? []).sorted { $0.precedesInCodePoints($1) }
            + Self.nativeSpellings(of: entry)
        let margin =
            entry.kind == .name && Self.isPlainAbroad(entry)
            ? PipelineConstants.sharedNameMargin : PipelineConstants.accentMargin
        for form in common.accentedForms(of: entry.spelling)
        where common.has(form, beside: entry.spelling, within: margin) {
            let hasCapital = SpellingForm.hasCapital(entry.spelling)
            if let own = written.first(where: { text in
                text.lowercased() == form && SpellingForm.hasCapital(text) == hasCapital
            }) {
                return own
            }
        }
        return nil
    }
}
