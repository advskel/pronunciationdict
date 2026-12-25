import PronounceKit

/// Letters of an abbreviation said one by one, the last change of a sound (REQ-IPA-11).
extension Merger {
    /// The entries with the letters of their initialisms apart (REQ-IPA-11).
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The entries, in the same order.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal static func withLettersApart(_ entries: [Entry]) throws(PipelineError) -> [Entry] {
        var written: [Entry] = []
        written.reserveCapacity(entries.count)
        for entry in entries {
            do {
                written.append(try entry.withLettersApart())
            } catch {
                throw .mergeFailed(spelling: entry.spelling, reason: "\(error)")
            }
        }
        return written
    }
}
