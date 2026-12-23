import Foundation
import PronounceKit

/// Writes the totals of the comparison with the private references as Markdown (REQ-EVAL-7).
///
/// It holds totals only, no word and no name of a reference, since it may go into the project
/// (D-434, D-445).
internal enum ReferenceReport {
    /// What a share is multiplied by.
    private static let percent = 100.0

    /// The names of the distances, nearest first.
    private static let distanceNames = ["same", "one off", "two off or stress", "far"]

    /// The names of the groups of missing headwords.
    private static let groupNames: [HeadwordGroup: String] = [
        .frequency: "In the word frequency list", .both: "In both references",
        .firstOnly: "In the first only", .secondOnly: "In the second only",
    ]

    /// The report.
    ///
    /// - Parameters:
    ///   - findings: What was found.
    ///   - date: The run's date.
    /// - Returns: The Markdown.
    internal static func markdown(_ findings: ReferenceFindings, date: String) -> String {
        let head = """
            # The private references, \(date)

            Our American pronunciations against two published dictionaries that the owner holds \
            and that are not in this project (`08` §3, REQ-EVAL-7, D-434, D-445). They only \
            measure: no entry is changed to match them. Dictionary: data version \
            \(findings.dataVersion). A sound is the same by REQ-MRG-2, one off by P-EVAL-3, two \
            off or stressed elsewhere, or far (REQ-REV-14). ə and ʌ, and -ʃənəl and -ʃnəl, read \
            alike.
            """
        let references = ReferencePlace.allCases.map { place in
            section(of: place, outcomes: findings.outcomes[place] ?? [])
        }
        let parts = [head] + references + [shared(findings.shared), headwords(findings.headwords)]
        return parts.joined(separator: "\n\n") + "\n"
    }

    /// One reference's section.
    ///
    /// - Parameters:
    ///   - place: The reference.
    ///   - outcomes: What became of its rows.
    /// - Returns: The Markdown.
    private static func section(of place: ReferencePlace, outcomes: [RowOutcome]) -> String {
        var missing = 0
        var unread = 0
        var noSuchPerson = 0
        for outcome in outcomes {
            switch outcome {
            case .compared:
                continue

            case .missing:
                missing += 1

            case .noSuchPerson:
                noSuchPerson += 1

            case .unread:
                unread += 1
            }
        }
        let rows = ReferenceFindings.compared(outcomes)
        let distances = distanceNames.joined(separator: " | ")
        return """
            ## The \(place.name) reference

            \(outcomes.count) headwords: \(rows.count) compared, \(missing) without an entry of \
            ours, \(unread) given only in part or in shorthand, \(noSuchPerson) about a person \
            or place that no entry of ours is about.

            | Our first sound | n | \(distances) |
            |---|---|---|---|---|---|
            \(table(of: rows, by: \.first))

            | The nearest sound we show | n | \(distances) |
            |---|---|---|---|---|---|
            \(table(of: rows, by: \.nearest))

            \(uses(of: rows))
            """
    }

    /// The lines of a table of distances: all rows, by popularity, by support, by single source,
    /// and by kind.
    ///
    /// - Parameters:
    ///   - rows: The rows.
    ///   - distance: Which distance to count.
    /// - Returns: The lines.
    private static func table(
        of rows: [ComparedRow], by distance: (ComparedRow) -> SoundDistance
    ) -> String {
        let popular = PipelineConstants.comparedPopularity
        var groups: [(name: String, rows: [ComparedRow])] = [
            ("All", rows),
            ("Popularity \(popular) or more", rows.filter { $0.popularity >= popular }),
            ("Less popular", rows.filter { $0.popularity < popular }),
            ("Two or more source families", rows.filter { $0.support == .severalFamilies }),
            ("One source family", rows.filter(\.hasOneFamily)),
            ("Only the AI answers", rows.filter { $0.support == .generatedOnly }),
        ]
        let families = PipelineConstants.sourcesByRank.compactMap { source in
            PipelineConstants.sourceProfiles[source]?.family
        }
        for (index, family) in families.enumerated()
        where families.firstIndex(of: family) == index {
            groups.append(
                ("Only \(family)", rows.filter { $0.support == .oneFamily(family) }))
        }
        for kind in EntryKind.allCases.sorted() {
            groups.append(("Kind: \(kind.code)", rows.filter { $0.kind == kind }))
        }
        let lines = groups.filter { !$0.rows.isEmpty }.map { name, rows in
            let shares = SoundDistance.nearestFirst.map { asked in
                share(rows.count { distance($0) == asked }, of: rows.count)
            }
            return "| \(name) | \(rows.count) | " + shares.joined(separator: " | ") + " |"
        }
        return lines.joined(separator: "\n")
    }

    /// The sentence on the words whose noun and verb a reference says differently.
    ///
    /// - Parameter rows: The reference's rows.
    /// - Returns: The sentence.
    private static func uses(of rows: [ComparedRow]) -> String {
        let outcomes = rows.compactMap(\.uses)
        let right = outcomes.count { $0 == .bothRight(startsAlike: true) }
        let otherFirst = outcomes.count { $0 == .bothRight(startsAlike: false) }
        let both = share(right + otherFirst, of: outcomes.count)
        return "The noun and the verb said differently: \(outcomes.count) words. Our cards have "
            + "both right on \(right + otherFirst) (\(both)), beginning with the other use on "
            + "\(otherFirst); on \(outcomes.count { $0 == .notSplit }) no card says which use it "
            + "is, on \(outcomes.count { $0 == .soundMissing }) a sound is missing, and on "
            + "\(outcomes.count { $0 == .wrongUse }) a use is wrong."
    }

    /// The section on the words both references have.
    ///
    /// - Parameter words: The words.
    /// - Returns: The Markdown.
    private static func shared(_ words: [SharedWord]) -> String {
        let popular = { (words: [SharedWord]) in
            words.count { $0.popularity >= PipelineConstants.comparedPopularity }
        }
        let otherFirst = words.filter(\.bothDifferFromFirst)
        let agreed = otherFirst.filter(\.isAgreed)
        let otherAll = words.filter(\.bothDifferFromAll)
        let agreedAll = otherAll.filter(\.isAgreed)
        let lines = [
            ("Words both have", words),
            ("Our first sound is in both", words.filter(\.bothHaveFirst)),
            ("Both differ from our first sound", otherFirst),
            ("... and agree with each other", agreed),
            ("Both differ from every sound we show", otherAll),
            ("... and agree with each other", agreedAll),
        ]
        .map { "| \($0) | \($1.count) | \(popular($1)) |" }
        return """
            ## Both references together

            | | Words | Popularity \(PipelineConstants.comparedPopularity) or more |
            |---|---|---|
            \(lines.joined(separator: "\n"))
            """
    }

    /// The section on the headwords the dictionary lacks.
    ///
    /// - Parameter counts: The counts.
    /// - Returns: The Markdown.
    private static func headwords(_ counts: HeadwordCounts) -> String {
        let cells = { (groups: [HeadwordGroup]) in
            [HeadwordFate.asked, .knownWords, .builtForm, .corrected, .notRead]
                .map { String(counts.count($0, in: groups)) }
                .joined(separator: " | ")
        }
        let lines = HeadwordGroup.ordered.map { "| \(groupNames[$0] ?? "") | \(cells([$0])) |" }
        return """
            ## Headwords of Wiktionary that we lack (REQ-GEN-1, D-446)

            | | To ask | Phrases of known words | Forms the lookup builds | Corrected to another \
            word | A digit or no vowel letter |
            |---|---|---|---|---|---|
            \(lines.joined(separator: "\n"))
            | All | \(cells(HeadwordGroup.ordered)) |
            """
    }

    /// A share in percent.
    ///
    /// - Parameters:
    ///   - count: The count.
    ///   - total: The total.
    /// - Returns: The share, or a dash for a total of none.
    private static func share(_ count: Int, of total: Int) -> String {
        total == 0 ? "-" : String(format: "%.1f%%", Double(count) / Double(total) * percent)
    }
}
