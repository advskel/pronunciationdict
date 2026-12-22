import PronounceKit

/// The entries of one spelling, by merge key, as the category step changes them (REQ-CAT-1,
/// REQ-CAT-4, REQ-CAT-5, REQ-CAT-7).
internal struct CategoryGroup {
    /// The merge key.
    internal let key: String

    /// The entries.
    internal private(set) var drafts: [EntryDraft]

    /// The kinds the answer gave, the main one first; empty without an answer.
    internal private(set) var order: [EntryKind] = []

    /// Whether the answer named a sound that no entry has any more (REQ-CAT-4).
    internal private(set) var hasStaleSound = false

    /// The name lists.
    private let names: NameLists

    /// The kinds of the entries, the main one first: those of the answer, then the others in
    /// P-ENT-1's order (REQ-IDX-3).
    internal var kinds: [EntryKind] {
        let present = Set(drafts.map(\.entryID.kind))
        return order.filter(present.contains)
            + present.subtracting(order).sorted()
    }

    /// Groups the entries of a merge key.
    ///
    /// - Parameters:
    ///   - key: The merge key.
    ///   - drafts: Its entries.
    ///   - names: The name lists.
    internal init(key: String, drafts: [EntryDraft], names: NameLists) {
        self.key = key
        self.drafts = drafts
        self.names = names
    }

    /// Gives each `topic` its answer's kind, or `word` without one, and each fictional entry of
    /// Wikipedia its series (REQ-CAT-1, REQ-CAT-5).
    ///
    /// - Parameter answers: The accepted answers.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func answerTopics(_ answers: CategoryAnswers) throws(PipelineError) {
        for index in drafts.indices {
            let entry = drafts[index].entry
            guard entry.kind == .topic || entry.kind == .fiction else {
                continue
            }
            let answer = answers.topic(TopicID(spelling: entry.spelling, context: entry.context))
            guard let kind = answer?.kind ?? (entry.kind == .topic ? .word : nil) else {
                continue
            }
            drafts[index].spelling = answer?.written ?? drafts[index].spelling
            switch kind {
            case .fiction:
                try change(index, to: kind, context: answer?.series ?? entry.context)

            case .word, .name:
                let form = plainForm(of: drafts[index], as: kind)
                drafts[index].units = drafts[index].plainUnits(as: kind)
                drafts[index].isArticle = true
                try change(index, to: kind, context: "")
                drafts[index].entryID.form = form

            default:
                try change(index, to: kind, context: entry.context)
            }
        }
        try joinEqual()
    }

    /// The form of spelling a topic takes as a plain entry: that of the plain entry it joins, or
    /// one of its own when its accents stand it apart, as they would in the merge (D-227):
    /// *Conté* the crayon is no *conte*.
    ///
    /// - Parameters:
    ///   - draft: The topic.
    ///   - kind: The kind it takes, `word` or `name`.
    /// - Returns: The form.
    private func plainForm(of draft: EntryDraft, as kind: EntryKind) -> SpellingForm {
        let plain = drafts.filter { $0.entryID.kind == kind }
        let spelling = draft.entry.spelling
        if let same = plain.first(where: { ExactText($0.entry.spelling) == ExactText(spelling) }) {
            return same.entryID.form
        }
        let accents = SpellingForm.accents(of: spelling)
        guard !accents.isEmpty, let main = plain.first(where: { $0.entryID.form == .main }),
            !draft.sounds.contains(where: main.has)
        else {
            return .main
        }
        return SpellingForm(accents: accents, isCapitalsOnly: false)
    }

    /// Gives an AI-only `word` the kind and the description of the list its answer was made for
    /// (REQ-CAT-1).
    ///
    /// - Parameter list: What the list says.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func take(_ list: ListCategory) throws(PipelineError) {
        for index in drafts.indices
        where drafts[index].entryID.kind == .word && drafts[index].isGeneratedOnly {
            drafts[index].listDetail = list.detail
            try change(index, to: list.kind, context: "")
        }
        try joinEqual()
    }

    /// Makes the `word` that is a brand's name, a possessive such as *wendy's*, that brand, with
    /// its capitals where no source gives any (REQ-CAT-1, D-410).
    ///
    /// - Parameter brand: The brand.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func take(_ brand: BrandFact) throws(PipelineError) {
        for index in drafts.indices where drafts[index].entryID.kind == .word {
            if !drafts[index].hasCaseAwareSpelling {
                drafts[index].spelling = brand.name
            }
            drafts[index].listDetail = brand.category.detail
            try change(index, to: brand.category.kind, context: "")
        }
        try joinEqual()
    }

    /// Applies the answer for the spelling (REQ-CAT-4).
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - isFictionAnswer: Whether a `name` that only the AI answers give was made for the list
    ///     `fiction`, and so is treated as a `word` is.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func apply(_ answer: SpellingCategories, isFictionAnswer: Bool)
        throws(PipelineError)
    {
        for kind in answer.meanings.map(\.kind) where !order.contains(kind) {
            order.append(kind)
        }
        let plainWords = drafts.indices.filter { drafts[$0].entryID.kind == .word }
        guard plainWords.count <= 1 else {
            // D-189, D-227: words that stand apart keep their kind; only the order is taken.
            return
        }
        var moving =
            plainWords.first
            ?? drafts.indices.first { index in
                isFictionAnswer && drafts[index].entryID.kind == .name
                    && drafts[index].isGeneratedOnly
            }
        if let index = moving, order.contains(drafts[index].entryID.kind) {
            moving = nil
        }
        let sounds = answer.meanings.map { sound(of: $0) }
        for (place, meaning) in answer.meanings.enumerated() {
            guard let sound = sounds[place] else {
                continue
            }
            let others = sounds.compactMap(\.self).filter { !$0.isSameSound(as: sound) }
            try take(meaning, sound: sound, others: others, moving: &moving)
        }
        if let index = moving, let first = answer.meanings.first {
            // Every meaning has its entry already, so the word joins the main one's.
            try change(index, to: first.kind, context: first.context)
        }
        try joinEqual()
        try respell(answer)
    }

    /// Adds a `fiction` meaning with a series, last, to a spelling the dictionary has only as
    /// something else (REQ-CAT-7, D-403).
    ///
    /// - Parameter series: The series.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func addFiction(series: String) throws(PipelineError) {
        guard !drafts.contains(where: { $0.entryID.kind == .fiction }),
            let sound = drafts.first(where: \.entry.isPlain)?.sounds.first
        else {
            return
        }
        order = kinds
        let meaning = CategoryMeaning(
            kind: .fiction, ipa: sound.text, detail: nil, series: series, spelling: nil)
        try add(meaning, sound: sound, others: [])
        order.append(.fiction)
    }

    /// The group's own pronunciation with the sound a meaning names, or the group's first when
    /// none has it any more (REQ-CAT-4).
    ///
    /// - Parameter meaning: The meaning.
    /// - Returns: The sound, or nil for a group without one.
    private mutating func sound(of meaning: CategoryMeaning) -> AmericanIPA? {
        let ordered = drafts.filter(\.entry.isPlain) + drafts.filter { !$0.entry.isPlain }
        let sounds = ordered.flatMap(\.sounds)
        if let named = try? AmericanIPA(meaning.ipa),
            let found = sounds.first(where: { $0.isSameSound(as: named) })
        {
            return found
        }
        hasStaleSound = true
        return sounds.first
    }

    /// Finds or makes the entry of one meaning (REQ-CAT-4).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    ///   - others: The other meanings' sounds.
    ///   - moving: The place of the `word` that no meaning calls a word, until one takes it.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func take(
        _ meaning: CategoryMeaning, sound: AmericanIPA, others: [AmericanIPA], moving: inout Int?
    ) throws(PipelineError) {
        let present = drafts.indices.filter { index in
            let entry = drafts[index].entry
            return entry.kind == meaning.kind && drafts[index].has(sound)
                && (meaning.kind != .fiction
                    || SpellingKeys.searchKey(entry.context)
                        == SpellingKeys.searchKey(meaning.context))
        }
        if present.count == 1, let detail = meaning.detail, drafts[present[0]].entry.detail == nil {
            drafts[present[0]].aiDetail = detail
            try drafts[present[0]].rebuild(names: names)
        }
        let hasPlain = present.contains { drafts[$0].entry.isPlain }
        if let index = moving, !hasPlain, drafts[index].has(sound) {
            // The word was this all along: *Massachusetts* is a place.
            drafts[index].units.removeAll { unit in
                !unit.isSame(as: sound) && others.contains { unit.isSame(as: $0) }
            }
            if present.isEmpty {
                drafts[index].aiDetail = meaning.detail
            }
            try change(index, to: meaning.kind, context: meaning.context)
            moving = nil
        } else if present.isEmpty {
            try add(meaning, sound: sound, others: others)
        }
    }

    /// Adds a plain entry for a meaning no entry has, with the pronunciations of its sound
    /// (REQ-CAT-4).
    ///
    /// They come from the plain entry that has the sound, else from any. When it is that
    /// entry's first sound, the entry's other sounds that no meaning has are variants of it and
    /// come too, as its original-language ones do.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    ///   - others: The other meanings' sounds.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func add(_ meaning: CategoryMeaning, sound: AmericanIPA, others: [AmericanIPA])
        throws(PipelineError)
    {
        let holders = drafts.filter { $0.has(sound) }
        guard let holder = holders.first(where: \.entry.isPlain) ?? holders.first else {
            return
        }
        let isFirst = holder.sounds.first?.isSameSound(as: sound) == true
        let units = holder.units.filter { unit in
            unit.isSame(as: sound)
                || (isFirst && !others.contains { unit.isSame(as: $0) })
        }
        let entryID = EntryID(mergeKey: key, kind: meaning.kind, context: meaning.context)
        let kept = meaning.kind == .word ? units : units.map(\.withoutPartsOfSpeech)
        var draft = try EntryDraft(entryID: entryID, units: kept, names: names)
        draft.aiDetail = meaning.detail
        try draft.rebuild(names: names)
        drafts.append(draft)
    }

    /// Gives an entry a kind and a context.
    ///
    /// - Parameters:
    ///   - index: The entry's place.
    ///   - kind: The kind.
    ///   - context: The context.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func change(_ index: Int, to kind: EntryKind, context: String)
        throws(PipelineError)
    {
        var entryID = EntryID(
            mergeKey: drafts[index].entryID.mergeKey, kind: kind, context: context)
        entryID.form = drafts[index].entryID.form
        drafts[index].entryID = entryID
        if kind != .word {
            drafts[index].units = drafts[index].units.map(\.withoutPartsOfSpeech)
        }
        try drafts[index].rebuild(names: names)
    }

    /// Joins the entries that now have one kind and one context (REQ-CAT-4, REQ-CAT-5).
    ///
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func joinEqual() throws(PipelineError) {
        var joined: [EntryDraft] = []
        for draft in drafts {
            // REQ-ENT-2: one entry for a kind, a spelling, and a context, whatever set the
            // spellings apart before.
            let index = joined.firstIndex { other in
                other.entryID == draft.entryID
                    || (other.entry.kind == draft.entry.kind
                        && ExactText(other.entry.context) == ExactText(draft.entry.context)
                        && ExactText(other.entry.spelling) == ExactText(draft.entry.spelling))
            }
            guard let index else {
                joined.append(draft)
                continue
            }
            joined[index].join(draft)
            try joined[index].rebuild(names: names)
        }
        drafts = joined
    }

    /// Gives the plain entries the answer's capitals (REQ-CAT-4).
    ///
    /// A `word` takes them only when no source with capitals spells it, and a `name` only when
    /// they start with one (D-224).
    ///
    /// - Parameter answer: The answer.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func respell(_ answer: SpellingCategories) throws(PipelineError) {
        for index in drafts.indices where drafts[index].entry.isPlain {
            let entry = drafts[index].entry
            guard let meaning = answer.meanings.first(where: { $0.kind == entry.kind }) else {
                continue
            }
            let spelling = meaning.spelling ?? answer.spelling
            let startsWithCapital = spelling.first?.isUppercase == true
            let isTaken =
                switch entry.kind {
                case .word:
                    !drafts[index].hasCaseAwareSpelling

                case .name:
                    startsWithCapital

                default:
                    true
                }
            if isTaken, ExactText(spelling) != ExactText(entry.spelling),
                SpellingKeys.sameIgnoringCase(spelling, entry.spelling)
            {
                drafts[index].spelling = spelling
                try drafts[index].rebuild(names: names)
            }
        }
    }
}
