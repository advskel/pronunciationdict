/// What a run of direct calls counts to know when to stop (REQ-GEN-12, P-GEN-13, D-519).
internal struct DirectTally: Sendable {
    /// Why the run stops, the first reason found, or nil while it goes on.
    internal private(set) var stopReason: String?

    /// The chunks put aside, each with its reason.
    internal private(set) var aside: [String] = []

    /// The chunks put aside since the last one kept.
    private var asideInARow = 0

    /// The finished chunks since the last one that told a used share.
    private var silentInARow = 0

    /// A used share in words.
    ///
    /// - Parameter used: The share, from 0 to 1.
    /// - Returns: Such as `42% of the week used`.
    internal static func text(_ used: Double) -> String {
        "\(Int((used * 100).rounded()))% of the week used"
    }

    /// Stops the run, unless it stops already.
    ///
    /// - Parameter reason: Why.
    internal mutating func stop(_ reason: String) {
        stopReason = stopReason ?? reason
    }

    /// Counts a chunk whose answers are kept.
    internal mutating func countKept() {
        asideInARow = 0
    }

    /// Counts a chunk that a filter of the model's refused, which says nothing of the others.
    ///
    /// - Parameter chunk: The chunk and its reason.
    internal mutating func countRefused(_ chunk: String) {
        aside.append(chunk)
    }

    /// Counts a chunk put aside, and stops the run after P-GEN-13's number in a row.
    ///
    /// - Parameter chunk: The chunk and its reason.
    internal mutating func countAside(_ chunk: String) {
        aside.append(chunk)
        asideInARow += 1
        if asideInARow >= PipelineConstants.directMostAside {
            stop("\(asideInARow) chunks in a row were put aside")
        }
    }

    /// Checks the used share of the week's limit that a chunk told.
    ///
    /// The share is the only guard of the owner's limit, so a run that cannot see it stops.
    ///
    /// - Parameters:
    ///   - used: The share, or nil when no call told it.
    ///   - mark: The share at which the run stops.
    ///   - isFinished: Whether the chunk's calls all gave an answer.
    internal mutating func countShare(_ used: Double?, mark: Double, isFinished: Bool) {
        if let used {
            silentInARow = 0
            if used >= mark {
                stop("the share of the week's limit is reached, \(Self.text(used))")
            }
        } else if isFinished {
            silentInARow += 1
            if silentInARow >= PipelineConstants.directMostSilent {
                stop("\(silentInARow) chunks in a row told no used share of the week's limit")
            }
        }
    }
}
