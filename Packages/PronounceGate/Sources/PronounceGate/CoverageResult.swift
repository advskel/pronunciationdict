/// A package's line coverage over its own sources (REQ-DEV-6).
internal struct CoverageResult: Equatable {
    /// How many per cent make a whole.
    private static let wholePercent = 100

    /// How many tenths make one.
    private static let tenths = 10

    /// How many of the lines the tests ran.
    internal let covered: Int

    /// How many lines of the package's sources can run.
    internal let lines: Int

    /// Whether the coverage is at or above the floor (P-DEV-1).
    ///
    /// A package with no line that can run has nothing to cover, and passes.
    internal var meetsFloor: Bool {
        covered * Self.wholePercent >= GateConstants.coverageFloorPercent * lines
    }

    /// The result as a line for the developer.
    internal var text: String {
        let floor = "floor \(GateConstants.coverageFloorPercent)%, P-DEV-1"
        if lines == 0 {
            return "coverage: no line of the package's sources can run (\(floor))"
        }
        let perMille = covered * Self.wholePercent * Self.tenths / lines
        let percent = "\(perMille / Self.tenths).\(perMille % Self.tenths)%"
        let verdict = meetsFloor ? "ok" : "error: under the floor"
        return "coverage: \(verdict): \(percent), \(covered) of \(lines) lines (\(floor))"
    }
}
