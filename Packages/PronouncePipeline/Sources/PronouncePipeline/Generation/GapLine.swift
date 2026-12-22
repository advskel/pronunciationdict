import PronounceKit

/// One line of a chunk: a spelling, for a place its context "Name, State", and for a word of a
/// fictional name its series and the whole name (REQ-GEN-1, D-403).
internal struct GapLine: Hashable, Sendable, Codable {
    /// How many cells of a line as text stand before the detail: the spelling and the context.
    private static let cellsBeforeDetail = 2

    /// The spelling as asked.
    internal let spelling: String

    /// The context, empty for a word or a name.
    internal let context: String

    /// The whole fictional name the spelling is a word of, which an accepted answer takes as its
    /// detail (REQ-GEN-4, D-403); empty otherwise.
    internal var detail = ""

    /// The line as the generator is given it: `spelling`, `spelling | context`, or
    /// `spelling | context | detail`, as the instructions write it (REQ-GEN-3).
    internal var text: String {
        let cells = detail.isEmpty ? [spelling, context] : [spelling, context, detail]
        return context.isEmpty && detail.isEmpty
            ? spelling : cells.joined(separator: PipelineConstants.lineSeparator)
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

    /// Makes a line for a word of a fictional name.
    ///
    /// - Parameters:
    ///   - spelling: The word.
    ///   - context: The series.
    ///   - detail: The whole name, or no text when the word is all of it.
    internal init(spelling: String, context: String, detail: String) {
        self.init(spelling: spelling, context: context)
        self.detail = detail
    }

    /// Reads a line as the generator is given it.
    ///
    /// - Parameter text: The text.
    internal init(text: String) {
        let cells = text.components(separatedBy: PipelineConstants.lineSeparator)
        self.init(
            spelling: cells[0],
            context: cells.count > 1 ? cells[1] : "",
            detail: cells.dropFirst(Self.cellsBeforeDetail).joined(
                separator: PipelineConstants.lineSeparator)
        )
    }
}
