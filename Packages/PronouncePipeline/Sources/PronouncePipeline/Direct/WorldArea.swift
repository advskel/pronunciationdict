/// The parts of the world in the order in which names are asked (D-494).
internal enum WorldArea: Int, Comparable, Sendable {
    /// A country outside the West and Latin America.
    case other = 0

    /// No source tells the country.
    case unknown = 1

    /// The West and Latin America.
    case west = 2

    /// Whether names of one part are asked before those of another.
    ///
    /// - Parameters:
    ///   - lhs: One part.
    ///   - rhs: The other.
    /// - Returns: True when they are.
    internal static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// The part of the world of a name: outside the West when any of its countries is.
    ///
    /// - Parameter areas: The parts its countries are in.
    /// - Returns: The first part asked; unknown for no country.
    internal static func first(of areas: some Sequence<Self>) -> Self {
        areas.min() ?? .unknown
    }
}
