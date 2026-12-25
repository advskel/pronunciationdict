import Foundation

/// Writes what the review's last step leaves to ask to `data/out/`, with the lines whose answer is
/// certain and the doubtful pronunciations (REQ-REV-5, REQ-REV-7, REQ-REV-10, REQ-REV-11,
/// REQ-REV-14, REQ-REV-15).
internal struct ReviewFiles {
    /// How many lines are put in text at once: `say` has more than half a million.
    private static let batch = 20_000

    /// The repository's folder.
    internal let root: URL

    /// Writes the files.
    ///
    /// - Parameters:
    ///   - outcome: What the step made.
    ///   - natives: What is to be asked of Wikidata's native spellings.
    ///   - proposals: The changes to ask a second reviewer about, those of the other lists.
    /// - Throws: `PipelineError.writeFailed`.
    internal func write(
        _ outcome: ReviewOutcome, natives: NativeReview, proposals: [ReviewProposal]
    ) throws(PipelineError) {
        try write(natives.lines, to: ReviewList.natives.questionsPath)
        try write(natives.controls, to: ReviewList.natives.controlsPath)
        let asked = ReviewProposal.inOrder(proposals + natives.proposals)
            .map { LookLine(proposal: $0) }
        try write(outcome.orderLines, to: ReviewList.order.questionsPath)
        try write(outcome.controls.orderLines, to: ReviewList.order.controlsPath)
        try write(outcome.sayLines, to: ReviewList.say.questionsPath)
        try write(outcome.controls.sayLines, to: ReviewList.say.controlsPath)
        try write(asked, to: ReviewList.looks.questionsPath)
        try write(outcome.controls.lookLines, to: ReviewList.looks.controlsPath)
        try write(outcome.soundLines, to: ReviewList.sounds.questionsPath)
        try write(outcome.controls.soundLines, to: ReviewList.sounds.controlsPath)
        try SafeFile.write(
            Data(outcome.measure.doubtfulText().utf8),
            to: root.appendingPathComponent(PipelineConstants.doubtfulPath))
    }

    /// Writes lines as JSON.
    ///
    /// - Parameters:
    ///   - lines: The lines.
    ///   - path: The file, from the repository's folder.
    /// - Throws: `PipelineError.writeFailed`.
    private func write(_ lines: [some ReviewLine], to path: String) throws(PipelineError) {
        var data = Data()
        for start in stride(from: 0, to: lines.count, by: Self.batch) {
            let end = min(start + Self.batch, lines.count)
            data += Data(CategoryLines.text(of: Array(lines[start..<end])).utf8)
        }
        try SafeFile.write(data, to: root.appendingPathComponent(path))
    }
}
