import Foundation

/// The result of one call of a batch, a line of the server's file (REQ-GEN-16).
internal struct BatchResult: Decodable, Sendable {
    /// What became of the call.
    private struct Outcome: Decodable, Sendable {
        /// The error, with another around it.
        let error: Failure?

        /// The model's message, if there is one.
        let message: Message?

        /// The word for what became of it: `succeeded`, `errored`, `canceled`, or `expired`.
        let type: String
    }

    /// An error as the server tells it.
    private struct Failure: Decodable, Sendable {
        /// The error itself.
        let error: Detail?
    }

    /// What an error says.
    private struct Detail: Decodable, Sendable {
        /// The words.
        let message: String
    }

    /// The model's message.
    private struct Message: Decodable, Sendable {
        /// Its parts.
        let content: [Part]

        /// The model's ID.
        let model: String

        /// Why the model stopped.
        let stopReason: String?

        /// The tokens.
        let usage: Usage
    }

    /// A part of a message: a text, or a thought without one.
    private struct Part: Decodable, Sendable {
        /// The text.
        let text: String?
    }

    /// The tokens of a call.
    private struct Usage: Decodable, Sendable {
        /// Those read.
        let inputTokens: Int

        /// Those written.
        let outputTokens: Int
    }

    /// Why a model stops that has said all.
    private static let wholeReason = "end_turn"

    /// Why a model stops that has written as much as it may.
    private static let lengthReason = "max_tokens"

    /// Why a model stops when a filter takes the question for something else, a list of rare names
    /// for a cipher.
    private static let refusalReason = "refusal"

    /// The call's name.
    internal let customId: String

    /// What became of it.
    private let result: Outcome

    /// What it cost, in dollars; nothing without a message, which the server does not charge.
    internal var cost: Double {
        guard let message = result.message else {
            return 0
        }
        return PipelineConstants.batchPrices[message.model]?.cost(
            input: Double(message.usage.inputTokens),
            output: Double(message.usage.outputTokens)) ?? 0
    }

    /// The reply, as a direct call would give it; incomplete, with the reason, when the model did
    /// not say all.
    internal var reply: DirectReply {
        guard let message = result.message else {
            return DirectReply(failure: result.error?.error?.message ?? "the call \(result.type)")
        }
        let text = message.content.compactMap(\.text).joined()
        if message.stopReason == Self.lengthReason {
            // Its last line may be cut off; what is missing is asked again.
            let end = text.lastIndex(where: \.isNewline) ?? text.startIndex
            return DirectReply(text: String(text[..<end]))
        }
        if message.stopReason == Self.refusalReason {
            var refusal = DirectReply(failure: "a filter of the model's refused it")
            refusal.isRefused = true
            return refusal
        }
        guard message.stopReason == Self.wholeReason else {
            return DirectReply(
                failure: "the model stopped early: \(message.stopReason ?? "no reason told")")
        }
        return DirectReply(text: text)
    }

    /// Reads a file of results, a line each.
    ///
    /// - Parameter data: The file.
    /// - Returns: The results of this tool's calls.
    /// - Throws: A decoding error for a line that is no result.
    internal static func list(_ data: Data) throws -> [Self] {
        try data.split(separator: UInt8(ascii: "\n"))
            .map { try BatchServer.decoder.decode(Self.self, from: $0) }
            .filter { $0.customId.hasPrefix(BatchCall.keyPrefix) }
    }
}
