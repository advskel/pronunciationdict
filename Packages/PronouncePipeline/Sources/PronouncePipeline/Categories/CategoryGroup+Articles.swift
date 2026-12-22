import PronounceKit

/// How an article joins the plain entry that is the same thing (REQ-CAT-5, D-421, D-427).
extension CategoryGroup {
    /// Joins the article on a common noun with the plain word it is about (REQ-CAT-5, D-421).
    ///
    /// *Potato* the article and *potato* the word are one thing, which stays a `word` and takes
    /// the article's description; a `medicine`'s article gives the word its kind, too.
    ///
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func joinArticlesOnNouns() throws(PipelineError) {
        guard
            let word = drafts.firstIndex(where: { draft in
                draft.entryID.kind == .word && draft.entryID.context.isEmpty
                    && !SpellingForm.hasCapital(draft.entry.spelling)
            })
        else {
            return
        }
        let articles = drafts.indices.filter { index in
            let draft = drafts[index]
            let words = (draft.entry.detail ?? "").lowercased().split { !$0.isLetter }
            return (draft.entryID.kind == .science || draft.entryID.kind == .medicine)
                && draft.isTitledWithSpelling && !draft.isOverridden
                && drafts[word].isSaidNearly(as: draft)
                && !words.contains { PipelineConstants.skyWords.contains(String($0)) }
        }
        guard !articles.isEmpty else {
            return
        }
        for index in articles {
            let article = drafts[index]
            drafts[word].units += article.units.map { $0.withoutDetail(isBehind: true) }
            drafts[word].articleDetail = drafts[word].articleDetail ?? article.entry.detail
        }
        let isMedicine = articles.contains { drafts[$0].entryID.kind == .medicine }
        if isMedicine, !drafts[word].isOverridden {
            order = order.map { $0 == .word ? .medicine : $0 }
            try change(word, to: .medicine, context: "")
        } else {
            try drafts[word].rebuild(names: names)
        }
        drafts = drafts.indices.filter { !articles.contains($0) }.map { drafts[$0] }
        try joinEqual()
    }

    /// Joins each entry titled with the spelling to the plain entry of its kind, which is the same
    /// thing: *Nepal* the word, which the answer calls a place, and Wikipedia's article *Nepal*
    /// (REQ-CAT-5, D-427).
    ///
    /// Its pronunciations count as any other source's, and its description is the entry's. VOA's,
    /// which is only a country, gives way to one the entry has.
    ///
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal mutating func joinTitled() throws(PipelineError) {
        for index in drafts.indices
        where drafts[index].isTitledWithSpelling && drafts[index].entryID.kind.allowsContext
            && drafts[index].entryID.kind != .fiction && !drafts[index].isOverridden
        {
            let titled = drafts[index]
            let plain = drafts.first { draft in
                draft.entryID.kind == titled.entryID.kind && draft.entryID.context.isEmpty
                    && !draft.isOverridden
                    && SpellingKeys.mergeKey(draft.entry.spelling)
                        == SpellingKeys.mergeKey(titled.entry.spelling)
            }
            guard let plain else {
                continue
            }
            if plain.entry.detail != nil,
                titled.units.allSatisfy({ $0.source == PipelineConstants.voa })
            {
                drafts[index].units = titled.units.map { $0.withoutDetail(isBehind: false) }
            }
            drafts[index].entryID = plain.entryID
        }
        try joinEqual()
    }
}
