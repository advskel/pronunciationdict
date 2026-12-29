import PronounceKit

/// An entry at the end of the merge: what makes it one, the pronunciations that joined it, and
/// what the category step gives it (REQ-CAT-4, REQ-CAT-5).
internal struct EntryDraft: Sendable {
    /// What makes it one entry.
    internal var entryID: EntryID

    /// The pronunciations that joined it.
    internal var units: [MergeUnit]

    /// The capitals the category step gives it, if any.
    internal var spelling: String?

    /// The description of the list its answer was made for, such as Wikidata's of a brand
    /// (REQ-CAT-1), if any.
    internal var listDetail: String?

    /// The description of an article titled with the spelling that joined it, if any (REQ-CAT-5,
    /// D-415).
    internal var articleDetail: String?

    /// The description the AI pass wrote for it, if any (D-406).
    internal var aiDetail: String?

    /// What the review says of the word, if it covers it (REQ-REV-4).
    internal var review: ReviewedWord?

    /// For a word cut out of a longer name, the merge key of that name (REQ-MRG-12, D-423).
    internal var longerName: ExactText?

    /// For a word cut out of longer names, whether the AI answers for the list `headwords` alone
    /// give every one of them (REQ-IDX-5, D-446).
    internal var isInHeadwordsOnly = false

    /// Whether it is an article that became a plain entry (REQ-CAT-5), whose capitals are its
    /// title's.
    internal var isArticle = false

    /// The entry as it stands.
    internal private(set) var entry: Entry

    /// How its sources spell it: with the accents that the entry's spelling leaves out where the
    /// word frequency list has it plain (REQ-MRG-8, D-455).
    internal var ownSpelling: String {
        // Most names have no accent anywhere, and nothing was taken off them.
        let hasAccent = units.contains { unit in
            SpellingKeys.withoutAccents(unit.spelling) != unit.spelling
        }
        return entryID.kind == .name && hasAccent
            ? EntryBuilder.ownSpelling(of: entryID, units: units, given: spelling) : entry.spelling
    }

    /// The entry's sounds: its American pronunciations, in order.
    internal var sounds: [AmericanIPA] {
        entry.pronunciations.compactMap(\.americanIPA)
    }

    /// Whether only the AI answers give it an American pronunciation (D-351).
    internal var isGeneratedOnly: Bool { entry.isGeneratedOnly }

    /// Whether it is a name that only the answers of `world-names` give (D-470).
    internal var isAddedName: Bool { units.allSatisfy(\.isAddedName) }

    /// Whether the override list gives it, so that nothing changes its kind (REQ-CAT-1).
    internal var isOverridden: Bool { units.contains { $0.source == PipelineConstants.override } }

    /// Whether a source with capitals, other than the AI answers, spells it (REQ-CAT-4).
    internal var hasCaseAwareSpelling: Bool {
        units.contains { $0.profile.isCaseAware && $0.source != PipelineConstants.generated }
    }

    /// Makes a draft and its entry.
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - units: The pronunciations, at least one.
    ///   - names: The name lists, for a `name`'s detail (REQ-ENT-6).
    /// - Throws: `PipelineError.mergeFailed` when the entry breaks a rule of `04` §1.
    internal init(entryID: EntryID, units: [MergeUnit], names: NameLists) throws(PipelineError) {
        self.entryID = entryID
        self.units = units
        entry = try EntryBuilder.entry(
            entryID: entryID,
            units: units,
            names: names,
            given: GivenTexts(
                spelling: nil, listDetail: nil, articleDetail: nil, aiDetail: nil, review: nil)
        )
    }

    /// Whether one of its pronunciations is the same sound as another (REQ-MRG-2).
    ///
    /// - Parameter sound: The other.
    /// - Returns: True when it has the sound.
    internal func has(_ sound: AmericanIPA) -> Bool {
        sounds.contains { $0.isSameSound(as: sound) }
    }

    /// Takes in an entry that is the same thing (REQ-CAT-4, REQ-CAT-5); the entry must then be
    /// made again.
    ///
    /// An entry that takes in an article keeps the capitals it has, when a source with capitals
    /// gives them: *karaoke* and the article *Karaoke* are *karaoke*.
    ///
    /// - Parameter other: The other entry.
    internal mutating func join(_ other: Self) {
        guard isArticle == other.isArticle || other.isArticle else {
            var main = other
            main.join(self)
            self = main
            return
        }
        if spelling == nil {
            let keepsOwn = other.isArticle && !isArticle && hasCaseAwareSpelling
            spelling = keepsOwn ? entry.spelling : other.spelling
        }
        units += other.units
        listDetail = listDetail ?? other.listDetail
        articleDetail = articleDetail ?? other.articleDetail
        aiDetail = aiDetail ?? other.aiDetail
    }

    /// Makes the entry again after a change.
    ///
    /// - Parameter names: The name lists.
    /// - Throws: `PipelineError.mergeFailed` when the entry breaks a rule of `04` §1.
    internal mutating func rebuild(names: NameLists) throws(PipelineError) {
        entry = try EntryBuilder.entry(
            entryID: entryID,
            units: units,
            names: names,
            given: GivenTexts(
                spelling: spelling,
                listDetail: listDetail,
                articleDetail: articleDetail,
                aiDetail: aiDetail,
                review: review
            )
        )
    }
}
