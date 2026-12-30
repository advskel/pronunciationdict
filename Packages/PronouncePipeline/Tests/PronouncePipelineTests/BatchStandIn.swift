import Foundation
import Synchronization

@testable import PronouncePipeline

/// A stand-in for the server's batches, without a network (REQ-GEN-16).
internal final class BatchStandIn: Sendable {
    /// What happens to a request that makes a batch.
    internal enum Making: Sendable {
        /// The batch is made, and the answer is lost.
        case lostAnswer

        /// Nothing is made, and no answer comes.
        case lostRequest

        /// The server refuses.
        case refused
    }

    /// A batch, with each call's name and lines.
    internal struct Batch: Sendable {
        /// Its calls.
        internal let calls: [(key: String, lines: [String])]

        /// How often it was looked at.
        internal var looks = 0
    }

    /// What the server holds.
    private struct State: Sendable {
        /// The batches, in the order they were made.
        var batches: [Batch] = []

        /// What happens to the next requests that make a batch.
        var making: [Making] = []

        /// The headers of the last request.
        var headers: [String: String] = [:]

        /// How often a batch is looked at before it has ended.
        var looksNeeded: Int
    }

    /// The answer that stands for a refusal of the model's.
    internal static let refusal = "refused"

    /// The good status.
    private static let fine = 200

    /// The status of a refusal.
    private static let refused = 400

    /// The tokens read that every result tells.
    internal static let read = 9_000

    /// The tokens written that every result tells.
    internal static let written = 18_000

    /// What the server holds.
    private let state: Mutex<State>

    /// Gives the text of an answer, or nil for a call that fails.
    private let answer: @Sendable (_ lines: [String]) -> String?

    /// The batches made.
    internal var batches: [Batch] { state.withLock(\.batches) }

    /// How many calls were taken, in all batches.
    internal var calls: Int { batches.map(\.calls.count).reduce(0, +) }

    /// The headers of the last request.
    internal var headers: [String: String] { state.withLock(\.headers) }

    /// Makes a server.
    ///
    /// - Parameters:
    ///   - looksNeeded: How often a batch is looked at before it has ended.
    ///   - making: What happens to the first requests that make a batch.
    ///   - answer: Gives the text of an answer, or nil for a call that fails.
    internal init(
        looksNeeded: Int,
        making: [Making],
        answer: @escaping @Sendable (_ lines: [String]) -> String?
    ) {
        self.answer = answer
        state = Mutex(State(making: making, looksNeeded: looksNeeded))
    }

    /// Makes a server that answers every call right.
    ///
    /// - Parameters:
    ///   - looksNeeded: How often a batch is looked at before it has ended.
    ///   - making: What happens to the first requests that make a batch.
    internal convenience init(looksNeeded: Int, making: [Making]) {
        self.init(looksNeeded: looksNeeded, making: making) { lines in
            lines.map(DirectStandIn.answer).joined(separator: "\n")
        }
    }

    /// Makes a server whose batches end at the first look.
    ///
    /// - Parameter answer: Gives the text of an answer, or nil for a call that fails.
    internal convenience init(answer: @escaping @Sendable (_ lines: [String]) -> String?) {
        self.init(looksNeeded: 1, making: [], answer: answer)
    }

    /// Some JSON.
    ///
    /// - Parameter object: What it holds.
    /// - Returns: Its bytes.
    /// - Throws: An error for what JSON cannot hold.
    private static func json(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object)
    }

    /// Lets every batch end at the next look.
    internal func end() {
        state.withLock { $0.looksNeeded = 1 }
    }

    /// Answers a request.
    ///
    /// - Parameter request: The request.
    /// - Returns: The answer and its status.
    /// - Throws: An error for a request or an answer that is lost.
    internal func send(_ request: URLRequest) throws -> (Data, Int) {
        state.withLock { $0.headers = request.allHTTPHeaderFields ?? [:] }
        let path = request.url?.path.components(separatedBy: "/batches").last ?? ""
        if let body = request.httpBody {
            return try make(body)
        }
        if path.isEmpty {
            let all = batches.indices.reversed().map { described($0, isEnded: false) }
            return (try Self.json(["data": Array(all)]), Self.fine)
        }
        let parts = path.split(separator: "/")
        let place = Int(parts[0].dropFirst("batch_".count)) ?? 0
        if parts.count > 1 {
            return (try results(place), Self.fine)
        }
        let isEnded = state.withLock { state in
            state.batches[place].looks += 1
            return state.batches[place].looks >= state.looksNeeded
        }
        return (try Self.json(described(place, isEnded: isEnded)), Self.fine)
    }

    /// Makes a batch.
    ///
    /// - Parameter body: The request's body.
    /// - Returns: The answer and its status.
    /// - Throws: An error for a request or an answer that is lost.
    private func make(_ body: Data) throws -> (Data, Int) {
        let fate = state.withLock { $0.making.isEmpty ? nil : $0.making.removeFirst() }
        if fate == .refused {
            let words = ["message": "Your credit balance is too low"]
            return (try Self.json(["type": "error", "error": words]), Self.refused)
        }
        guard fate != .lostRequest else {
            throw URLError(.notConnectedToInternet)
        }
        let object = try JSONSerialization.jsonObject(with: body) as? [String: Any]
        let asked = (object?["requests"] as? [[String: Any]] ?? []).map { call in
            let params = call["params"] as? [String: Any]
            let turns = params?["messages"] as? [[String: String]]
            let lines = (turns?.first?["content"] ?? "").split(separator: "\n").map(String.init)
            return (key: call["custom_id"] as? String ?? "", lines: lines)
        }
        let place = state.withLock { state in
            state.batches.append(Batch(calls: asked))
            return state.batches.count - 1
        }
        guard fate != .lostAnswer else {
            throw URLError(.timedOut)
        }
        return (try Self.json(described(place, isEnded: false)), Self.fine)
    }

    /// What the server says of a batch.
    ///
    /// - Parameters:
    ///   - place: Its place.
    ///   - isEnded: Whether it has ended.
    /// - Returns: The object.
    private func described(_ place: Int, isEnded: Bool) -> [String: Any] {
        let count = batches[place].calls.count
        return [
            "id": "batch_\(place)", "processing_status": isEnded ? "ended" : "in_progress",
            "created_at": Date().addingTimeInterval(1).ISO8601Format(),
            "request_counts": [
                "processing": isEnded ? 0 : count, "succeeded": isEnded ? count : 0,
                "errored": 0, "canceled": 0, "expired": 0,
            ],
        ]
    }

    /// The results of a batch, the last call's first.
    ///
    /// - Parameter place: The batch's place.
    /// - Returns: The file.
    /// - Throws: An error for what JSON cannot hold.
    private func results(_ place: Int) throws -> Data {
        var file = Data()
        for call in batches[place].calls.reversed() {
            var result: [String: Any] = [
                "type": "errored", "error": ["error": ["message": "Internal server error"]],
            ]
            if let text = answer(call.lines) {
                let isRefused = text == Self.refusal
                result = [
                    "type": "succeeded",
                    "message": [
                        "model": PipelineConstants.directNamesModel,
                        "stop_reason": isRefused ? "refusal" : "end_turn",
                        "content": [
                            ["type": "thinking", "thinking": ""], ["type": "text", "text": text],
                        ],
                        "usage": ["input_tokens": Self.read, "output_tokens": Self.written],
                    ],
                ]
            }
            file += try Self.json(["custom_id": call.key, "result": result]) + Data("\n".utf8)
        }
        return file
    }

    /// Has nothing to clean up.
    deinit {
        // Nothing.
    }
}
