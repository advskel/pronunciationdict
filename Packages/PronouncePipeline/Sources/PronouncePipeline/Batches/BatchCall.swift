import Foundation

/// One call of a batch: a chunk's open lines, with the list's instructions (REQ-GEN-16).
internal struct BatchCall: Sendable {
    /// What begins the name of every call of this tool, among others of the same account.
    internal static let keyPrefix = "say-me-"

    /// How much of the hash is in a call's name, of which the server takes 64 characters.
    private static let hashLength = 48

    /// The list, which says the model and the effort.
    internal let list: DirectList

    /// The instructions, as the system prompt.
    internal let instructions: String

    /// The lines asked.
    internal let lines: [String]

    /// The call's name, the same for the same question, so that an answer paid for is found again.
    internal let key: String

    /// The most that the call is taken to cost, in dollars (P-GEN-15).
    internal var estimate: Double {
        let bytes = instructions.utf8.count + question.utf8.count
        let written: Int
        switch list {
        case .knownPeople:
            written = PipelineConstants.batchTokensPerPerson

        case .missingNames:
            written = PipelineConstants.batchTokensPerName
        }
        return PipelineConstants.batchPrices[list.model]?.cost(
            input: Double(bytes) / PipelineConstants.batchBytesPerToken,
            output: Double(lines.count * written)) ?? .infinity
    }

    /// The lines as the model gets them, as data.
    private var question: String { lines.map { $0 + "\n" }.joined() }

    /// The call as the server takes it.
    internal var body: BatchBody.Call {
        BatchBody.Call(
            customId: key,
            params: BatchBody.Message(
                model: list.model,
                maxTokens: PipelineConstants.batchOutputTokens,
                system: instructions,
                messages: [BatchBody.Turn(role: "user", content: question)],
                outputConfig: BatchBody.Output(effort: list.effort)
            ))
    }

    /// Makes a call.
    ///
    /// - Parameters:
    ///   - lines: The lines to ask.
    ///   - list: Their list.
    ///   - instructions: The instructions.
    internal init(_ lines: [String], of list: DirectList, instructions: String) {
        self.lines = lines
        self.list = list
        self.instructions = instructions
        let whole = [list.model, list.effort, instructions] + lines
        let hash = Fetcher.sha256(of: Data(whole.joined(separator: "\n").utf8))
        key = Self.keyPrefix + hash.prefix(Self.hashLength)
    }
}
