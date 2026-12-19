import Foundation
import Observation
import PronounceFallback

/// The evaluation run on an iPhone in a Debug build: asks every item of the evaluation set
/// through the engines a search uses and writes the answers file to share by AirDrop (D-294,
/// REQ-EVAL-4).
///
/// The app shows it only in a Debug build, and only a Debug build carries the set (D-294).
@MainActor
@Observable
public final class PhoneEvaluation {
    /// Where a run stands.
    public enum Phase: Sendable, Equatable {
        /// Not started.
        case ready

        /// Asking: so many items answered of so many.
        case running(done: Int, total: Int)

        /// Done: the answers file to share.
        case finished(URL)

        /// The answers file could not be written.
        case failed
    }

    /// Where the run stands.
    public private(set) var phase = Phase.ready

    /// The items, in the set's order.
    public let queries: [EvaluationQuery]

    /// The engines asked, as a search asks them.
    private let fallback: Fallback

    /// The answers file the run writes.
    private let file: URL

    /// Makes a run.
    ///
    /// - Parameters:
    ///   - setText: The evaluation set's text (`data/eval/testset.jsonl`).
    ///   - fallback: The engines to ask.
    ///   - file: The answers file to write, named for the engine.
    public init(setText: String, fallback: Fallback, file: URL) {
        queries = EvaluationQuery.read(setText)
        self.fallback = fallback
        self.file = file
    }

    /// Asks every item in turn and writes the answers file at the end; does nothing while a run
    /// is under way (D-294).
    public func run() async {
        if case .running = phase {
            return
        }
        var lines: [String] = []
        phase = .running(done: 0, total: queries.count)
        for query in queries {
            lines.append(await EvaluationRun.answer(query, fallback: fallback))
            phase = .running(done: lines.count, total: queries.count)
        }
        do {
            try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: file, options: .atomic)
            phase = .finished(file)
        } catch {
            phase = .failed
        }
    }

    /// Lets the run go with its screen.
    deinit {
        // Nothing to release: the answers file is written whole at the end.
    }
}
