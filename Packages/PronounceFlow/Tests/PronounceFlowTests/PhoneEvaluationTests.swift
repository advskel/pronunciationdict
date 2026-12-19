import Foundation
import PronounceFallback
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the evaluation run on an iPhone (D-294).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct PhoneEvaluationTests {
    @Test
    internal func `D-294 the run asks every item and writes the answers file`() async throws {
        let set = """
            {"spelling": "delulu", "kind": "word", "context": null}
            {"spelling": "Leominster", "kind": "place", "context": "Leominster, Massachusetts"}

            """
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".jsonl")
        defer { try? FileManager.default.removeItem(at: file) }
        let model = StandInAppleModel(AppleModelAnswer(ipa: "dəˈlulu", kind: .word))
        let engine = AppleModelEngine(model: model)
        let run = PhoneEvaluation(setText: set, fallback: Fallback(engines: [engine]), file: file)
        #expect(run.phase == .ready)
        await run.run()
        #expect(run.phase == .finished(file))
        let text = try String(contentsOf: file, encoding: .utf8)
        let lines = text.split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines.last?.hasPrefix(#"{"spelling": "Leominster", "kind": "place", "#) == true)
        #expect(lines.allSatisfy { $0.contains("dəˈlulu") })
        // Each item is warmed up first, as typing does (REQ-FB-11).
        #expect(model.prewarms == 2)
    }
}
