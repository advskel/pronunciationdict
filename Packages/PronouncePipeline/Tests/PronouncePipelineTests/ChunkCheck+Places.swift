@testable import PronouncePipeline

/// The judgment of a chunk of places, which most tests of it are about (REQ-GEN-4).
extension ChunkCheck {
    /// Judges a chunk of places, or of lines without a context.
    ///
    /// - Parameters:
    ///   - lines: The lines asked.
    ///   - canaries: The canaries.
    ///   - answers: The answers.
    internal init(lines: [GapLine], canaries: [Canary], answers: [String]) {
        self.init(lines: lines, canaries: canaries, answers: answers, list: .places)
    }
}
