/// What the category step and the review give an entry, beside what its sources give (REQ-CAT-1,
/// REQ-CAT-4, REQ-REV-4).
internal struct GivenTexts: Sendable {
    /// The capitals the step gives it, if any (REQ-CAT-4).
    internal let spelling: String?

    /// The description of the list an AI answer was made for, if any (REQ-CAT-1).
    internal let listDetail: String?

    /// The description of an article titled with the spelling that joined it, if any (REQ-CAT-5).
    internal let articleDetail: String?

    /// The description the AI pass wrote, if any, used only when nothing else gives one, and
    /// then marked (D-406).
    internal let aiDetail: String?

    /// What the review says of a word it covers (REQ-REV-4).
    internal let review: ReviewedWord?
}
