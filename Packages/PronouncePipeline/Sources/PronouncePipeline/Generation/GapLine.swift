import PronounceKit

/// One line of a chunk: a spelling, and for a place its context "Name, State" (REQ-GEN-1).
internal struct GapLine: Hashable, Sendable, Codable {
    /// The spelling as asked.
    internal let spelling: String

    /// The context, empty for a word or a name.
    internal let context: String

    /// The line as the generator is given it: `spelling` or `spelling | context`, as the
    /// instructions write it (REQ-GEN-3).
    internal var text: String {
        context.isEmpty ? spelling : spelling + PipelineConstants.lineSeparator + context
    }

    /// What an answer is matched to the line by: the spelling's search key and the exact
    /// context (D-318).
    internal var match: GapMatch {
        GapMatch(key: SpellingKeys.searchKey(spelling), context: context)
    }

    /// A line without a context: a word or a name.
    ///
    /// - Parameter spelling: The spelling.
    internal init(spelling: String) {
        self.init(spelling: spelling, context: "")
    }

    /// Makes a line.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - context: The context, empty for a word or a name.
    internal init(spelling: String, context: String) {
        self.spelling = spelling
        self.context = context
    }

    /// Reads a line as the generator is given it.
    ///
    /// - Parameter text: The text.
    internal init(text: String) {
        guard let range = text.range(of: PipelineConstants.lineSeparator) else {
            self.init(spelling: text)
            return
        }
        self.init(
            spelling: String(text[..<range.lowerBound]),
            context: String(text[range.upperBound...]))
    }
}
