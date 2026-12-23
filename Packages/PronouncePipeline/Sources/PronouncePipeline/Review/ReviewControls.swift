/// The lines of `order`, `say`, and `looks` whose answer is certain, which `build` writes to be
/// hidden among those asked (REQ-REV-11).
internal struct ReviewControls: Sendable, Hashable {
    /// The lines of `order`.
    internal var orderLines: [OrderLine] = []

    /// The lines of `say`.
    internal var sayLines: [SayLine] = []

    /// The lines of `looks`.
    internal var lookLines: [LookLine] = []
}
