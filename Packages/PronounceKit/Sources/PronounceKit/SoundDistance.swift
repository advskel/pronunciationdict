/// How far one pronunciation is from another, in the four classes the review and the private
/// references measure in (REQ-REV-14, REQ-EVAL-7).
public enum SoundDistance: Sendable, Hashable, Comparable {
    /// Farther than two sounds off.
    case far

    /// One sound off, with the primary stress on the right syllable (P-EVAL-3's close).
    case oneOff

    /// The same sounds (REQ-MRG-2).
    case same

    /// Two sounds off, or stressed elsewhere.
    case twoOff

    /// The classes, the nearest first.
    public static let nearestFirst: [Self] = [.same, .oneOff, .twoOff, .far]

    /// The class's place among them.
    private var place: Int { Self.nearestFirst.firstIndex(of: self) ?? 0 }

    /// Puts the comparison of two pronunciations in its class.
    ///
    /// - Parameters:
    ///   - isSame: Whether they count as the same.
    ///   - isClose: Whether they are close.
    ///   - edits: The fewest phonemes inserted, deleted, or substituted between them.
    internal init(isSame: Bool, isClose: Bool, edits: Int) {
        if isSame {
            self = .same
        } else if isClose {
            self = .oneOff
        } else if edits <= KitConstants.twoOffEdits {
            self = .twoOff
        } else {
            self = .far
        }
    }

    /// Orders the classes, the nearest first.
    ///
    /// - Parameters:
    ///   - lhs: One class.
    ///   - rhs: Another class.
    /// - Returns: True when `lhs` is nearer.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.place < rhs.place
    }
}
