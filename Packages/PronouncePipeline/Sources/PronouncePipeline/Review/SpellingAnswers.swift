import Foundation

/// The accepted answers of the review's lists `order` and `say`, from `data/review/` (REQ-REV-5 to
/// REQ-REV-7).
internal struct SpellingAnswers: Sendable {
    /// No answers.
    internal static let empty = Self([], seen: [])

    /// The answers, by the fingerprint of the entries each is about.
    private let byFingerprint: [String: SpellingAnswer]

    /// The search keys with an answer, whichever entries it is about.
    private let keys: Set<String>

    /// The fingerprints of every line an accepted chunk covered, those whose answer left nothing
    /// to save included (REQ-REV-14).
    internal let fingerprints: Set<String>

    /// Indexes answers.
    ///
    /// - Parameters:
    ///   - answers: The answers; of two about the same entries, the later counts.
    ///   - seen: The fingerprints of the lines of `say` that accepted chunks covered.
    internal init(_ answers: [SpellingAnswer], seen: Set<String>) {
        byFingerprint = Dictionary(answers.map { ($0.fingerprint, $0) }) { _, later in later }
        keys = Set(answers.map(\.key))
        fingerprints = seen.union(answers.map(\.fingerprint))
    }

    /// Reads the accepted chunks of both lists.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        var answers: [SpellingAnswer] = []
        var seen: Set<String> = []
        for list in [ReviewList.order, .say] {
            for name in ReviewChunkName.accepted(list, in: folder) {
                let file = "\(name).\(PipelineConstants.recordsExtension)"
                answers += try CategoryLines.read(
                    folder.appendingPathComponent(file), path: "\(path)/\(file)")
                guard list.savesFingerprints else {
                    continue
                }
                let covered = "\(name).\(PipelineConstants.reviewFingerprintsExtension)"
                guard
                    let data = FileManager.default.contents(
                        atPath: folder.appendingPathComponent(covered).path),
                    let text = String(data: data, encoding: .utf8)
                else {
                    throw .missingInput("\(path)/\(covered)")
                }
                seen.formUnion(text.split(separator: "\n").map(String.init))
            }
        }
        return Self(answers, seen: seen)
    }

    /// The answer about a spelling's entries as they are.
    ///
    /// - Parameter group: The entries.
    /// - Returns: The answer, or nil when there is none or they have changed since (REQ-REV-5).
    internal func answer(for group: ReviewGroup) -> SpellingAnswer? {
        byFingerprint[group.fingerprint].flatMap { $0.key == group.key ? $0 : nil }
    }

    /// Whether a spelling's answers are all about entries it no longer has (REQ-REV-12).
    ///
    /// - Parameter group: The entries.
    /// - Returns: True when they are.
    internal func isStale(for group: ReviewGroup) -> Bool {
        keys.contains(group.key) && !fingerprints.contains(group.fingerprint)
    }
}
