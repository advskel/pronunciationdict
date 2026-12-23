/// Which of the two private references one is; nothing in the project names them (D-445).
internal enum ReferencePlace: CaseIterable, Sendable {
    /// The first reference.
    case first

    /// The second reference.
    case second

    /// What a table and a report call it.
    internal var name: String { self == .first ? "first" : "second" }

    /// Reads a table's name of a reference.
    ///
    /// - Parameter name: The name.
    internal init?(name: String) {
        guard let place = Self.allCases.first(where: { $0.name == name }) else {
            return nil
        }
        self = place
    }
}
