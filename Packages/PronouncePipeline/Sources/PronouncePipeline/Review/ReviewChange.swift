/// A change to a spelling's entries that an accepted answer asks for (REQ-REV-10, REQ-REV-12).
///
/// A meaning is named by its place in its group's own order.
internal enum ReviewChange: Hashable, Sendable {
    /// A meaning that is missing.
    case addition(ReviewAddition)

    /// The explainer of a split word's use (REQ-REV-13).
    case explainer(place: Int, text: String)

    /// A wrong kind, series, or description, or a meaning the spelling does not have.
    case fix(ReviewFix)

    /// The meanings that come first, in order.
    case order([Int])

    /// The sound that comes first in a meaning, by its IPA.
    case sound(place: Int, ipa: String)

    /// What the report calls it.
    internal var name: String {
        switch self {
        case .addition:
            "meanings added"

        case .explainer:
            "explainers"

        case .fix(let fix):
            fix.isGone ? "meanings left out" : "kinds, series, and descriptions"

        case .order:
            "orders"

        case .sound:
            "first sounds"
        }
    }
}
