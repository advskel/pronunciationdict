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
    /// Every package has code, so a report that measured no line of its sources failed to
    /// measure them (a changed layout, or a report from another build), and fails (R2-12).
    internal var meetsFloor: Bool {
        lines > 0 && covered * Self.wholePercent >= GateConstants.coverageFloorPercent * lines
    }

    /// The result as a line for the developer.
    internal var text: String {
        let floor = "floor \(GateConstants.coverageFloorPercent)%, P-DEV-1"
        if lines == 0 {
            return "coverage: error: the report measured no line of the package's sources "
                + "(\(floor))"
        }
        let perMille = covered * Self.wholePercent * Self.tenths / lines
        let percent = "\(perMille / Self.tenths).\(perMille % Self.tenths)%"
        let verdict = meetsFloor ? "ok" : "error: under the floor"
        return "coverage: \(verdict): \(percent), \(covered) of \(lines) lines (\(floor))"
    }
}
