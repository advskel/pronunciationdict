import PronounceKit

/// Apple's on-phone model as an engine (REQ-FB-3): asked for the American IPA and a kind
/// through guided generation, its answer one record for the runner to check (`08` §1).
public struct AppleModelEngine: FallbackEngine {
    /// Apple's on-phone model's source code, never shown: a card names the engine in words
    /// (D-267).
    public static let code = FallbackConstants.appleModelSource

    /// The engine's source code (D-267).
    public let source = code

    /// The engine's confidence alone (P-CONF-8).
    public let confidence = FallbackConstants.appleModelConfidence

    /// The time the engine has for its whole answer, the retry included (P-FB-2, D-266, D-273).
    public let timeLimit: Duration? = FallbackConstants.appleModelTimeLimit

    /// The way the model is asked.
    private let model: any AppleModelAsking

    /// Makes the engine.
    ///
    /// - Parameter model: The way the model is asked; by default the system's.
    public init(model: any AppleModelAsking = SystemAppleModel()) {
        self.model = model
    }

    /// The record of an answer, its context trimmed of spaces at its ends (D-300).
    ///
    /// A context the record format still refuses, or one left empty, is dropped with its kind:
    /// the pronunciation is kept in a `word`, or in a `name` when the model said person, so a
    /// valid pronunciation is not lost with its context.
    ///
    /// - Parameters:
    ///   - answer: The model's answer.
    ///   - query: The query, which spells the record.
    ///   - pronunciations: The answer's readings.
    /// - Returns: The record, or nil when even without a context it is not one.
    internal static func record(
        of answer: AppleModelAnswer, query: String, pronunciations: [RecordPronunciation]
    ) -> Record? {
        let context = answer.context.trimmingCharacters(in: .whitespaces)
        if let record = try? Record(
            spelling: query, kind: answer.kind, pronunciations: pronunciations, context: context)
        {
            return record
        }
        guard !context.isEmpty || answer.kind != .word && answer.kind != .name else {
            return nil
        }
        // D-300: the context is dropped, not the pronunciation.
        let kind: EntryKind = answer.kind == .person ? .name : .word
        return try? Record(spelling: query, kind: kind, pronunciations: pronunciations)
    }

    /// Whether the model can answer now, checked at each lookup (REQ-FB-5).
    ///
    /// - Returns: True when the system reports it available on P-VER-3.
    public func isAvailable() -> Bool {
        model.availability() == .available
    }

    /// Has the model load and read its instructions when it is available (REQ-FB-11, D-273).
    public func prewarm() {
        guard isAvailable() else {
            return
        }
        model.prewarm(
            instructions: AppleModelPrompt.instructions, opening: AppleModelPrompt.opening)
    }

    /// Asks the model greedily (D-265).
    ///
    /// - Parameter query: The query.
    /// - Returns: The answer.
    public func reply(to query: String) async -> EngineReply {
        await reply(to: query, attempt: 0)
    }

    /// Asks the model: greedily first, sampled with a fixed seed on REQ-FB-9's retry (D-265).
    ///
    /// - Parameters:
    ///   - query: The query as typed, without spaces at its ends.
    ///   - attempt: 0 for the first ask, 1 for the retry.
    /// - Returns: One record spelled as the query, with the kind and context the model gave
    ///   (D-263); `.invalid` when they make no record; `.nothing` for any error of the model,
    ///   which is never shown (REQ-FB-1, REQ-UI-16).
    public func reply(to query: String, attempt: Int) async -> EngineReply {
        let answer: AppleModelAnswer
        do {
            answer = try await model.answer(
                to: AppleModelPrompt.prompt(for: query),
                instructions: AppleModelPrompt.instructions,
                sampled: attempt > 0
            )
        } catch {
            return .nothing
        }
        // REQ-FB-3: the answer is read as General IPA (`03` §3.1), each reading of an optional
        // part a pronunciation; a symbol outside the table makes it invalid (REQ-FB-9).
        guard let readings = try? GeneralIPAReader.readings(of: answer.ipa) else {
            return .invalid
        }
        let pronunciations = readings.map { RecordPronunciation(ipa: $0.text, reviewed: false) }
        guard let record = Self.record(of: answer, query: query, pronunciations: pronunciations)
        else {
            return .invalid
        }
        return .records([record])
    }
}
