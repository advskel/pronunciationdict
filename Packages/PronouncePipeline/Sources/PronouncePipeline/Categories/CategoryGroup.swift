import PronounceKit

/// The entries of one spelling, by merge key, as the category step changes them (REQ-CAT-1,
/// REQ-CAT-4, REQ-CAT-5, REQ-CAT-7).
internal struct CategoryGroup {
    /// The merge key.
    internal let key: String

    /// The entries.
    internal var drafts: [EntryDraft]

    /// The kinds the answer gave, the main one first; empty without an answer.
    internal var order: [EntryKind] = []

    /// Whether the answer named a sound that no entry has any more (REQ-CAT-4).
    internal var hasStaleSound = false

    /// The sound of the answer's main meaning, which leads the entries of its kind (REQ-IDX-3,
    /// D-420).
    internal var mainSound: AmericanIPA?

    /// The name lists.
    internal let names: NameLists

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
    /// The articles titled with the spelling come first, so that another article joins the entry
    /// one of them makes, whatever the order they arrive in.
    ///
    /// - Parameter answers: The accepted answers.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func answerTopics(_ answers: CategoryAnswers) throws(PipelineError) {
        let titled = drafts.indices.filter { drafts[$0].isTitledWithSpelling }
        for index in titled + drafts.indices.filter({ !titled.contains($0) }) {
            let entry = drafts[index].entry
            guard entry.kind == .topic || entry.kind == .fiction, !drafts[index].isOverridden else {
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
                try settleArticle(index, as: kind)

            default:
                try change(index, to: kind, context: entry.context)
            }
        }
        try joinEqual()
    }

    /// Gives an article the AI pass calls a word or a name its place (REQ-CAT-5, D-415).
    ///
    /// It joins the plain entry of its kind, behind that entry's own sounds, when it is titled
    /// with the spelling or said nearly as that entry is first said; its description goes along
    /// only when both hold. One named as the spelling is that has no entry to join becomes the
    /// plain entry.
    ///
    /// Two join as any other source of the entry would, by rank: a `name`'s article named so,
    /// which is on the name itself (*Margot* ˈmɑɹɡoʊ), and one titled with a word whose first
    /// sound no two dictionaries agree on (*ciabatta*, which only Misaki says sɪˈbɑtə). Any other
    /// keeps its title as its context: *Cairo*, the warship USS Cairo.
    ///
    /// - Parameters:
    ///   - index: The article's place.
    ///   - kind: The kind, `word` or `name`.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private mutating func settleArticle(_ index: Int, as kind: EntryKind) throws(PipelineError) {
        let article = drafts[index]
        let form = plainForm(of: article, as: kind)
        let target = drafts.first { other in
            other.entryID.kind == kind && other.entryID.context.isEmpty
                && other.entryID.form == form
        }
        let isNear = target?.isSaidNearly(as: article) ?? false
        let isTitled = article.isTitledWithSpelling
        let isOnName = kind == .name && article.isNamedAsSpelling
        guard isTitled || isNear || isOnName || (target == nil && article.isNamedAsSpelling)
        else {
            try change(index, to: kind, context: article.entry.context)
            return
        }
        let keepsDetail = kind != .name
        drafts[index].isArticle = true
        if let target {
            let isSource = isOnName || (isTitled && !target.isFirstSoundAgreed)
            drafts[index].units = article.units.map { $0.withoutDetail(isBehind: !isSource) }
            drafts[index].articleDetail =
                keepsDetail && isTitled && isNear ? article.entry.detail : nil
        } else if !keepsDetail {
            drafts[index].units = article.units.map { $0.withoutDetail(isBehind: false) }
        }
        try change(index, to: kind, context: "")
        drafts[index].entryID.form = form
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
        let plain = drafts.filter { $0.entryID.kind == kind && $0.entryID.context.isEmpty }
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
        where isPlainWord(drafts[index]) && drafts[index].isGeneratedOnly {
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
        for index in drafts.indices where isPlainWord(drafts[index]) {
            if !drafts[index].hasCaseAwareSpelling {
                drafts[index].spelling = brand.name
            }
            drafts[index].listDetail = brand.category.detail
            try change(index, to: brand.category.kind, context: "")
        }
        try joinEqual()
    }

    /// Whether an entry is a `word` without a context whose kind may change: not one of the
    /// override list's (REQ-CAT-1).
    ///
    /// - Parameter draft: The entry.
    /// - Returns: True when it is.
    internal func isPlainWord(_ draft: EntryDraft) -> Bool {
        draft.entryID.kind == .word && draft.entryID.context.isEmpty && !draft.isOverridden
    }

    /// Gives an entry a kind and a context.
    ///
    /// - Parameters:
    ///   - index: The entry's place.
    ///   - kind: The kind.
    ///   - context: The context.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func change(_ index: Int, to kind: EntryKind, context: String)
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
    internal mutating func joinEqual() throws(PipelineError) {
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
    internal mutating func respell(_ answer: SpellingCategories) throws(PipelineError) {
        for index in drafts.indices where drafts[index].entry.isPlain {
            let entry = drafts[index].entry
            // D-425: a `name` may be the word of an answer that gives only a person.
            let named = answer.meanings.first { $0.kind == entry.kind }
            let person = answer.meanings.first { $0.kind == .person }
            guard let meaning = named ?? (entry.kind == .name ? person : nil) else {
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
