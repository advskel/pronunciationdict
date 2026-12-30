import PronounceKit

/// The names from around the world and the well-known people of the direct calls, which the merge
/// adds at its end (D-470, D-526).
extension Merger {
    /// Fits the whole names of well-known people to what the sources say of them (REQ-MRG-16).
    internal var wholeNames: WholeNameStep {
        WholeNameStep(
            articles: articlesOfPeople, asked: spellingsOfPeople.asked, evidence: evidence)
    }

    /// Whether an entry is added at the end, so that it changes nothing of the others: *Hanaya
    /// Yohei*, a chef, says nothing of the restaurants named after him.
    ///
    /// - Parameter draft: The entry.
    /// - Returns: True when it is.
    internal func isAdded(_ draft: EntryDraft) -> Bool {
        draft.isAddedName || evidence.isKnownPerson(draft.entry)
    }

    /// Adds the names from around the world (D-470) and the people; a name that the category
    /// step made too joins it.
    ///
    /// - Parameters:
    ///   - added: The names and the people.
    ///   - drafts: The entries, with their kinds.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func add(_ added: [EntryDraft], to drafts: inout [EntryDraft]) throws(PipelineError) {
        var places: [ExactText: Int] = [:]
        for (index, draft) in drafts.enumerated() where draft.entry.kind == .name {
            places[ExactText(draft.entry.spelling)] = index
        }
        for name in added {
            if name.entry.kind == .name, let place = places[ExactText(name.entry.spelling)] {
                drafts[place].units += name.units
                try drafts[place].rebuild(names: names)
            } else {
                drafts.append(name)
            }
        }
    }
}
