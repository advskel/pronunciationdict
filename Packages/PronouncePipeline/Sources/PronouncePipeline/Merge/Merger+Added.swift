import PronounceKit

/// The names from around the world, which the merge adds at its end (D-470).
extension Merger {
    /// Adds the names from around the world (D-470); one that the category step made too joins it.
    ///
    /// - Parameters:
    ///   - added: The names.
    ///   - drafts: The entries, with their kinds.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func add(_ added: [EntryDraft], to drafts: inout [EntryDraft]) throws(PipelineError) {
        var places: [ExactText: Int] = [:]
        for (index, draft) in drafts.enumerated() where draft.entry.kind == .name {
            places[ExactText(draft.entry.spelling)] = index
        }
        for name in added {
            if let place = places[ExactText(name.entry.spelling)] {
                drafts[place].units += name.units
                try drafts[place].rebuild(names: names)
            } else {
                drafts.append(name)
            }
        }
    }
}
