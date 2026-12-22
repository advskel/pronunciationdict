/// A category of the evaluation set (P-EVAL-2).
///
/// The cases are in alphabetical order; the report lists the categories in the order of
/// `PipelineConstants.evaluationFloors`.
internal enum EvaluationCategory: String, Sendable, Hashable, CaseIterable {
    /// Names of characters, places, and things of fiction, each with its series (D-403).
    case fictionalName = "fictional-name"

    /// Loanwords with both pronunciations, the American and the original (REQ-ENT-4).
    case loanword = "loanword"

    /// Massachusetts place names.
    case massachusettsPlace = "massachusetts-place"

    /// Surnames and given names.
    case name = "name"

    /// People with a stated pronunciation of their own name.
    case ownName = "own-name"

    /// Words with two or more pronunciations by meaning (D-289).
    case sameSpelling = "same-spelling"

    /// Slang.
    case slang = "slang"

    /// Other US place names.
    case usPlace = "us-place"

    /// The category's name in the report.
    internal var title: String {
        switch self {
        case .massachusettsPlace:
            "Massachusetts place names"

        case .usPlace:
            "Other US place names"

        case .ownName:
            "People's own names"

        case .name:
            "Surnames and given names"

        case .slang:
            "Slang"

        case .loanword:
            "Loanwords"

        case .sameSpelling:
            "Same-spelling words"

        case .fictionalName:
            "Fictional names"
        }
    }
}
