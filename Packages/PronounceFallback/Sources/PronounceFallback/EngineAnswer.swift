import PronounceKit

/// One engine's checked answer to a query (`08` §1).
public struct EngineAnswer: Sendable, Hashable {
    /// The engine that gave it.
    public let source: SourceCode

    /// The engine's confidence when it alone gives a pronunciation (P-CONF-8).
    public let confidence: Double

    /// The answer's records, checked.
    public let records: [Record]

    /// Makes an answer.
    ///
    /// - Parameters:
    ///   - source: The engine that gave it.
    ///   - confidence: The engine's confidence alone.
    ///   - records: The checked records.
    public init(source: SourceCode, confidence: Double, records: [Record]) {
        self.source = source
        self.confidence = confidence
        self.records = records
    }
}
