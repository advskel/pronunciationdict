/// How many missing headwords each group has, by what becomes of them.
internal struct HeadwordCounts: Sendable {
    /// The counts.
    private var counts: [HeadwordGroup: [HeadwordFate: Int]] = [:]

    /// Counts headwords.
    ///
    /// - Parameters:
    ///   - lines: The headwords.
    ///   - fates: What becomes of each.
    internal init(lines: [MissingHeadword], fates: [HeadwordFate]) {
        for (line, fate) in zip(lines, fates) {
            counts[line.group, default: [:]][fate, default: 0] += 1
        }
    }

    /// How many headwords of some groups have a fate.
    ///
    /// - Parameters:
    ///   - fate: The fate.
    ///   - groups: The groups counted together.
    /// - Returns: The count.
    internal func count(_ fate: HeadwordFate, in groups: [HeadwordGroup]) -> Int {
        groups.reduce(0) { $0 + (counts[$1]?[fate] ?? 0) }
    }
}
