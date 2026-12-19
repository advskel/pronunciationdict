import Foundation
import Testing

@testable import PronounceFlow

/// Tests of the evaluation run's texts (D-294, REQ-UI-4).
internal struct PhoneEvaluationTextTests {
    @Test
    internal func `D-294 the evaluation run's texts are in the String Catalog`() throws {
        let texts: [(LocalizedStringResource, String)] = [
            (DisplayTexts.runEvaluation, "Run evaluation"), (DisplayTexts.startEvaluation, "Start"),
            (DisplayTexts.shareAnswers, "Share answers"),
            (DisplayTexts.evaluationFailed, "The answers file could not be written."),
            (DisplayTexts.evaluationMissingSet, "testset.jsonl is not in this build."),
        ]
        for (resource, text) in texts {
            #expect(try DisplayTextsTests.shown(resource) == text)
        }
        #expect(DisplayTexts.evaluationProgress(done: 12, total: 361) == "Asked 12 of 361")
    }
}
