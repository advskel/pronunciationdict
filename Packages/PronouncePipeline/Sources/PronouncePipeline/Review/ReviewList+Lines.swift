/// What the lines of each list are.
extension ReviewList {
    /// The list's type of line, which says how a line reads and how its answer is judged.
    internal var lineType: any ReviewLine.Type {
        switch self {
        case .contexts, .looks, .order, .say, .search, .wordSenses:
            SenseControl.self
        }
    }
}
