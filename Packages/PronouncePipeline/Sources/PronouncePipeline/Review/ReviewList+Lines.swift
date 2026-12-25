/// What the lines of each list are.
extension ReviewList {
    /// The list's type of line, which says how a line reads and how its answer is judged.
    internal var lineType: any ReviewLine.Type {
        switch self {
        case .contexts:
            ContextLine.self

        case .search:
            SearchLine.self

        case .wordSenses:
            SenseControl.self

        case .looks:
            LookLine.self

        case .natives:
            NativeLine.self

        case .order:
            OrderLine.self

        case .say:
            SayLine.self

        case .sounds:
            SoundLine.self
        }
    }
}
