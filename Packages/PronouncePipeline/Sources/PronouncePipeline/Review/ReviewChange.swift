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

    /// A wrong pronunciation of a meaning, which is left out (REQ-REV-15).
    case removal(place: Int, ipa: String)

    /// A wrong pronunciation of a meaning, and the right one in its place (REQ-REV-15).
    case replacement(place: Int, ipa: String, other: String)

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

        case .removal:
            "wrong pronunciations left out"

        case .replacement:
            "wrong pronunciations replaced"

        case .sound:
            "first sounds"
        }
    }

    /// The change of a pronunciation in another meaning.
    ///
    /// - Parameter place: The meaning's place.
    /// - Returns: The change; itself for one of anything else.
    internal func moved(to place: Int) -> Self {
        switch self {
        case .removal(_, let ipa):
            .removal(place: place, ipa: ipa)

        case .replacement(_, let ipa, let other):
            .replacement(place: place, ipa: ipa, other: other)

        default:
            self
        }
    }
}
