import Foundation
import PronounceKit

/// The test before `world-names` (REQ-GEN-11, D-477): foreign people's names that two guides say
/// alike, against which the generator's American forms are scored before the run may start.
internal struct ForeignNames {
    /// One name of the test.
    internal struct Item: Decodable, Hashable, Sendable {
        /// The name.
        internal let spelling: String

        /// Whose name it is.
        internal let person: String

        /// What the guides say.
        internal let accepted: [String]
    }

    /// The names.
    internal let items: [Item]

    /// Holds the names.
    ///
    /// - Parameter items: The names.
    internal init(items: [Item]) {
        self.items = items
    }

    /// Reads the names in git.
    ///
    /// - Parameter root: The repository's folder.
    /// - Throws: `PipelineError` for a missing file or a line that is no item.
    internal init(root: URL) throws(PipelineError) {
        let path = PipelineConstants.foreignNamesPath
        items = try CategoryLines.read(root.appendingPathComponent(path), path: path)
    }

    /// Scores the generator's record lines: the first American form of each name, close (P-EVAL-3)
    /// or not to one the guides give.
    ///
    /// - Parameter lines: The lines; one that is no valid record counts as no answer.
    /// - Returns: The lines to print: the score, whether the run may start (P-GEN-11), and the
    ///   names that are not close.
    internal func score(_ lines: [String]) -> [String] {
        var answers: [String: Record] = [:]
        for line in lines {
            let name = ShortAnswer.name(of: line)
            if case .record(let record) = ShortAnswer.read(line, for: name) {
                answers[SpellingKeys.searchKey(name)] = record
            } else if let match = ChunkCheck.match(of: line),
                let record = try? AnswerCheck.check(lines: [line], query: match.key).first
            {
                answers[match.key] = record
            }
        }
        var close = 0
        var others: [String] = []
        for item in items {
            let record = answers[SpellingKeys.searchKey(item.spelling)]
            let canary = Canary(line: GapLine(spelling: item.spelling), accepted: item.accepted)
            if record.map({ ChunkCheck.isClose($0, canary: canary) }) == true {
                close += 1
            } else {
                let said = record?.pronunciations.first(where: \.language.isAmericanEnglish)?.ipa
                others.append(
                    "\(item.spelling) (\(item.person)): \(said ?? "no answer"), "
                        + "not \(item.accepted.joined(separator: ", "))")
            }
        }
        let verdict =
            close >= PipelineConstants.fewestCloseForeignNames
            ? "the run may start" : "the run does not start; ask the owner"
        return [
            "\(close) of \(items.count) close (P-GEN-11: "
                + "\(PipelineConstants.fewestCloseForeignNames)); \(verdict)."
        ] + others
    }
}
