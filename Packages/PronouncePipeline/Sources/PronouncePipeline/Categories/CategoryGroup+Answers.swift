import PronounceKit

/// How the answer for a spelling is applied to its entries (REQ-CAT-4, REQ-CAT-7).
extension CategoryGroup {
    /// Applies the answer for the spelling (REQ-CAT-4).
    ///
    /// Every meaning takes its sounds from the entries as they were before the first one was
    /// applied, so that the second meaning of *SNP* is not lost when the word becomes the first.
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
        let before = drafts
        let sounds = answer.meanings.map { sound(of: $0) }
        let bearers = zip(answer.meanings, sounds).map { meaning, sound in
            sound.map { isBearer(meaning, saidOtherwiseThan: $0, by: answer) } == true
        }
        mainSound = bearers.first == true ? nil : sounds.first.flatMap(\.self)
        var movable = movableEntries(by: answer, sounds: sounds, isFictionAnswer: isFictionAnswer)
        let isAlone = movable.count == 1
        for (place, meaning) in answer.meanings.enumerated() {
            guard let sound = sounds[place], !bearers[place] else {
                continue
            }
            let others = sounds.compactMap(\.self).filter { !$0.isSameSound(as: sound) }
            let spelling = meaning.spelling ?? answer.spelling
            try describe(meaning, sound: sound)
            if let index = mover(for: meaning, sound: sound, spelling: spelling, among: movable) {
                try move(index, to: meaning, sound: sound, others: others)
                movable.removeAll { $0 == index }
            } else if present(meaning, sound: sound).isEmpty {
                try add(meaning, sound: sound, others: others, from: before)
            }
        }
        if isAlone, let index = movable.first {
            // Every meaning has its entry already, so the word joins that of its own sound; a
            // person's word said otherwise is a name.
            let own = answer.meanings.indices.first { place in
                sounds[place].map { drafts[index].has($0) } == true
            }
            if let own {
                let meaning = answer.meanings[own]
                drafts[index].articleDetail = nil
                let kind = bearers[own] ? EntryKind.name : meaning.kind
                try change(joining: index, to: kind, context: meaning.context)
            }
        }
        try joinEqual()
        try respell(answer)
    }

    /// Adds a `fiction` meaning, last, to a spelling the dictionary has only as something else
    /// (REQ-CAT-7, D-403).
    ///
    /// - Parameters:
    ///   - name: The fictional name, whose capitals the meaning has (D-423).
    ///   - series: Its series.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func addFiction(_ name: FictionalName, series: String) throws(PipelineError) {
        guard !drafts.contains(where: { $0.entryID.kind == .fiction }),
            let sound = drafts.first(where: \.entry.isPlain)?.sounds.first
        else {
            return
        }
        order = kinds
        let meaning = CategoryMeaning(
            kind: .fiction, ipa: sound.text, detail: nil, series: series, spelling: name.text)
        try add(meaning, sound: sound, others: [], from: drafts)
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

    /// The entries that may become one of the answer's meanings (REQ-CAT-4, D-423): the plain
    /// `word`, when no meaning calls it a word; of several that stand apart (D-189, D-227), those
    /// whose sound no `word` meaning has; and without a word, when no meaning calls it a name, the
    /// `name` of an answer for the list `fiction` or one cut out of a longer name (REQ-MRG-12).
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - sounds: The meanings' sounds.
    ///   - isFictionAnswer: Whether an AI-only `name` was made for the list `fiction`.
    /// - Returns: The entries' places.
    private func movableEntries(
        by answer: SpellingCategories, sounds: [AmericanIPA?], isFictionAnswer: Bool
    ) -> [Int] {
        let words = drafts.indices.filter { isPlainWord(drafts[$0]) }
        if words.count > 1 {
            return words.filter { index in
                !zip(answer.meanings, sounds).contains { meaning, sound in
                    meaning.kind == .word && sound.map(drafts[index].has) == true
                }
            }
        }
        let only =
            words.first
            ?? drafts.indices.first { index in
                drafts[index].entryID.kind == .name
                    && (drafts[index].longerName != nil
                        || (isFictionAnswer && drafts[index].isGeneratedOnly))
            }
        return only.map { order.contains(drafts[$0].entryID.kind) ? [] : [$0] } ?? []
    }

    /// The entry that becomes a meaning: one that has its sound, spelled as the meaning is if
    /// there is one, unless a plain entry is the meaning already.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    ///   - spelling: The spelling the answer gives it.
    ///   - movable: The places of the entries that may become one.
    /// - Returns: The entry's place, or nil.
    private func mover(
        for meaning: CategoryMeaning, sound: AmericanIPA, spelling: String, among movable: [Int]
    ) -> Int? {
        guard !present(meaning, sound: sound).contains(where: { drafts[$0].entry.isPlain }) else {
            return nil
        }
        let sounding = movable.filter { drafts[$0].has(sound) }
        return sounding.first { ExactText(drafts[$0].entry.spelling) == ExactText(spelling) }
            ?? sounding.first
    }

    /// The entries that are a meaning already: of its kind, with its sound, and in `fiction` with
    /// its series.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    /// - Returns: The entries' places.
    private func present(_ meaning: CategoryMeaning, sound: AmericanIPA) -> [Int] {
        drafts.indices.filter { index in
            let entry = drafts[index].entry
            return entry.kind == meaning.kind && drafts[index].has(sound)
                && (meaning.kind != .fiction
                    || SpellingKeys.searchKey(entry.context)
                        == SpellingKeys.searchKey(meaning.context))
        }
    }

    /// Makes an entry a meaning: *Massachusetts* the word was the place all along (REQ-CAT-4).
    ///
    /// The sounds of the other meanings leave it, and so does the description of an article that
    /// joined it as a word (D-415).
    ///
    /// - Parameters:
    ///   - index: The entry's place.
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    ///   - others: The other meanings' sounds.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func move(
        _ index: Int, to meaning: CategoryMeaning, sound: AmericanIPA, others: [AmericanIPA]
    ) throws(PipelineError) {
        let isNew = present(meaning, sound: sound).isEmpty
        drafts[index].units.removeAll { unit in
            !unit.isSame(as: sound) && others.contains { unit.isSame(as: $0) }
        }
        drafts[index].articleDetail = nil
        if isNew {
            drafts[index].aiDetail = meaning.detail
        }
        try change(joining: index, to: meaning.kind, context: meaning.context)
    }

    /// Gives a word a kind and a context, and puts its sounds behind those of the plain entry
    /// that has them already, if any (REQ-CAT-4, D-426): *barry* of heraldry, ˈbɑɹi, which an
    /// answer calls a name, does not change how Barry is first said.
    ///
    /// - Parameters:
    ///   - index: The word's place.
    ///   - kind: The kind.
    ///   - context: The context.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func change(joining index: Int, to kind: EntryKind, context: String)
        throws(PipelineError)
    {
        let isJoining = drafts.indices.contains { other in
            other != index && drafts[other].entryID.kind == kind
                && ExactText(drafts[other].entryID.context) == ExactText(context)
        }
        if isJoining {
            for unit in drafts[index].units.indices {
                drafts[index].units[unit].isBehind = true
            }
        }
        try change(index, to: kind, context: context)
    }

    /// Whether a meaning is a person whom a source's entry already names, said otherwise than
    /// the answer has it (REQ-CAT-4, D-425).
    ///
    /// The question for *Swayze* listed CMUdict's sweɪz, which the answer gives the person;
    /// Patrick Swayze's own entry says ˈsweɪzi. A sound the answer calls a word too
    /// (*Geronimo*), or that several source families give the spelling (*Euler*), stands.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: The sound the answer has for it.
    ///   - answer: The answer.
    /// - Returns: True when the source's entries stand for the person.
    private func isBearer(
        _ meaning: CategoryMeaning,
        saidOtherwiseThan sound: AmericanIPA,
        by answer: SpellingCategories
    ) -> Bool {
        let bearers = drafts.filter { $0.entryID.kind == .person && !$0.entry.context.isEmpty }
        guard meaning.kind == .person, !bearers.isEmpty, !bearers.contains(where: { $0.has(sound) })
        else {
            return false
        }
        let isWord = answer.meanings.contains { other in
            other.kind == .word && (try? AmericanIPA(other.ipa))?.isSameSound(as: sound) == true
        }
        let units = drafts.filter(\.entry.isPlain).flatMap(\.units).filter { unit in
            unit.source != PipelineConstants.generated && unit.isSame(as: sound)
        }
        return !isWord
            && Set(units.map(\.profile.family)).count < PipelineConstants.attestingFamilies
    }

    /// Gives the one entry that is a meaning already the answer's description, when it has none
    /// (REQ-CAT-4).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func describe(_ meaning: CategoryMeaning, sound: AmericanIPA)
        throws(PipelineError)
    {
        let present = present(meaning, sound: sound)
        if present.count == 1, let detail = meaning.detail, drafts[present[0]].entry.detail == nil {
            drafts[present[0]].aiDetail = detail
            try drafts[present[0]].rebuild(names: names)
        }
    }

    /// Adds a plain entry for a meaning no entry has, with the pronunciations of its sound
    /// (REQ-CAT-4).
    ///
    /// They come from the plain entry that has the sound, else from any. When it is that
    /// entry's first sound, the entry's other sounds that no meaning has are variants of it and
    /// come too, as its original-language ones do. Their description does not come: it is of
    /// what that entry names (D-415).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - sound: Its sound.
    ///   - others: The other meanings' sounds.
    ///   - before: The entries whose pronunciations it may take.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func add(
        _ meaning: CategoryMeaning,
        sound: AmericanIPA,
        others: [AmericanIPA],
        from before: [EntryDraft]
    ) throws(PipelineError) {
        let holders = before.filter { $0.has(sound) }
        guard let holder = holders.first(where: \.entry.isPlain) ?? holders.first else {
            return
        }
        let isFirst = holder.sounds.first?.isSameSound(as: sound) == true
        let units = holder.units.filter { unit in
            unit.isSame(as: sound)
                || (isFirst && !others.contains { unit.isSame(as: $0) })
        }
        .map { $0.withoutDetail(isBehind: $0.isBehind) }
        let entryID = EntryID(mergeKey: key, kind: meaning.kind, context: meaning.context)
        let kept = meaning.kind == .word ? units : units.map(\.withoutPartsOfSpeech)
        var draft = try EntryDraft(entryID: entryID, units: kept, names: names)
        draft.aiDetail = meaning.detail
        if let spelling = meaning.spelling,
            SpellingKeys.sameIgnoringCase(spelling, draft.entry.spelling)
        {
            draft.spelling = spelling
        }
        try draft.rebuild(names: names)
        drafts.append(draft)
    }
}
