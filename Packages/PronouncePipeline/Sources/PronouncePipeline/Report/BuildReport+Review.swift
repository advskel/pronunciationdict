import PronounceKit

/// What the report says of the review's last step (REQ-REV-12, REQ-REV-14, REQ-OUT-2).
extension BuildReport {
    /// The names of the distances, the nearest first (REQ-REV-14).
    private static let distanceNames: [(SoundDistance, String)] = [
        (.same, "The same"), (.oneOff, "One sound off"), (.twoOff, "Two off, or the stress"),
        (.far, "Far"),
    ]

    /// How many hundredths make a whole.
    private static let percent = 100.0

    /// The section of the review's lists `order`, `say`, `looks`, and `sounds`.
    ///
    /// - Returns: The section's lines.
    internal func reviewSection() -> [String] {
        let review = merged.spellings
        let counts = review.counts
        var lines = [
            "### The review of every spelling (REQ-REV-5 to REQ-REV-15)", "",
            "- Spellings covered by an accepted answer: \(counts.covered); "
                + "covered before their entries changed: \(counts.stale)",
            "- Still to be asked: \(review.orderLines.count) with several meanings or sounds, "
                + "\(review.sayLines.count) others, of which "
                + "\(review.sayLines.count(where: \.isAskedFirst)) first; "
                + "\(review.proposals.count) changes to a second reviewer, "
                + "\(review.soundLines.count) doubtful pronunciations",
        ]
        lines += counts.made.sorted { $0.key < $1.key }.map { name, count in
            "- Changes made, \(name): \(count)"
        }
        lines += [
            "- Changes the second reviewer turned down: \(counts.refused); that could not be made "
                + "(REQ-ENT-2): \(counts.impossible)",
            "- Uses of split words without an explainer (REQ-REV-13): \(counts.unexplained)",
            "- Answers for names from around the world whose spelling the review had made a name "
                + "already (REQ-REV-17): \(counts.namesKnown)",
            "",
        ]
        return lines + measureTable(review.measure)
    }

    /// How many doubtful pronunciations each fate has (REQ-REV-15).
    ///
    /// - Parameter measure: The measure.
    /// - Returns: The counts in words.
    private func fates(of measure: SoundMeasure) -> String {
        let counts = Dictionary(grouping: measure.doubtful, by: \.fate).mapValues(\.count)
        return SoundFate.allCases.map { "\(counts[$0] ?? 0) \($0.rawValue)" }
            .joined(separator: ", ")
    }

    /// The table of how far the reviewers' pronunciations are from ours.
    ///
    /// - Parameter measure: The measure.
    /// - Returns: The table's lines; none before the first accepted answer.
    private func measureTable(_ measure: SoundMeasure) -> [String] {
        guard !measure.groups.isEmpty else {
            return []
        }
        let names = Self.distanceNames.map(\.1)
        var lines = [
            "How far a reviewer's own pronunciation is from our first one (REQ-REV-14); "
                + "`\(PipelineConstants.doubtfulPath)` lists the "
                + "\(measure.doubtful.count) doubtful, with what became of each (REQ-REV-15): "
                + fates(of: measure) + ".",
            "",
            "| Group | Spellings | " + names.joined(separator: " | ") + " |",
            "|---|---|" + names.map { _ in "---|" }.joined(),
        ]
        for (group, counts) in measure.groups.sorted(by: { $0.key < $1.key }) {
            let total = counts.values.reduce(0, +)
            let shares = Self.distanceNames.map { distance, _ in
                let share = Double(counts[distance] ?? 0) / Double(total)
                return (share * Self.percent).formatted(.number.precision(.fractionLength(1)))
                    + "%"
            }
            lines.append("| \(group) | \(total) | " + shares.joined(separator: " | ") + " |")
        }
        return lines + [""]
    }
}
