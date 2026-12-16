import PronounceKit

/// What makes records one entry: the same merge key, kind, and context (REQ-MRG-1, D-114), and
/// the same form of spelling where one is set apart (D-189, D-227).
///
/// The merge key and the context are compared as exact text, scalar by scalar (R1-47).
internal struct EntryID: Sendable, Hashable {
    /// The merge key of the spelling (REQ-KEY-4).
    internal let mergeKey: String

    /// The kind.
    internal let kind: EntryKind

    /// The context, as exact text.
    internal let context: String

    /// The form of spelling that sets the entry apart from the others of its key and kind.
    ///
    /// It is capitals only (D-189) or an accent (D-227); the main entry has `.main`.
    internal var form = SpellingForm.main

    /// Whether two values name the same entry.
    ///
    /// - Parameters:
    ///   - lhs: One value.
    ///   - rhs: Another.
    /// - Returns: True for the same kind and form and the same exact merge key and context.
    internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.kind == rhs.kind && lhs.form == rhs.form
            && ExactText(lhs.mergeKey) == ExactText(rhs.mergeKey)
            && ExactText(lhs.context) == ExactText(rhs.context)
    }

    /// The entry of the same key, kind, and context with another form of spelling.
    ///
    /// - Parameter form: The form.
    /// - Returns: The entry's identity.
    internal func with(_ form: SpellingForm) -> Self {
        var entryID = self
        entryID.form = form
        return entryID
    }

    /// Hashes the kind, the form, and the exact texts, so that equal values hash alike.
    ///
    /// - Parameter hasher: The hasher.
    internal func hash(into hasher: inout Hasher) {
        hasher.combine(ExactText(mergeKey))
        hasher.combine(kind)
        hasher.combine(ExactText(context))
        hasher.combine(form)
    }
}
