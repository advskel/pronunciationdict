import BARTG2P
import PronounceKit

/// The small model, swift-bart-g2p, bundled in the app (REQ-FB-2).
///
/// The model is not `Sendable` and keeps state it fills as it runs, so it lives in this actor.
/// It is loaded on first use; when loading fails the engine is unavailable, and the next lookup
/// tries again (REQ-FB-5).
public actor SmallModelEngine: FallbackEngine {
    /// The small model's source code, never shown: a card names the engine in words (D-259).
    public static let code = FallbackConstants.smallModelSource

    /// The engine's source code (D-259).
    nonisolated public let source = code

    /// The engine's confidence alone (P-CONF-8).
    nonisolated public let confidence = FallbackConstants.smallModelConfidence

    /// No time limit: only Apple's on-phone model has one (P-FB-2).
    nonisolated public let timeLimit: Duration? = nil

    /// Loads the model.
    private let load: @Sendable () -> sending (any WordPredicting)?

    /// The model, once loaded.
    private var predictor: (any WordPredicting)?

    /// Makes the engine on the model bundled with swift-bart-g2p.
    public init() {
        self.init { BARTG2P.fromBundle() }
    }

    /// Makes the engine on a model of the caller's.
    ///
    /// - Parameter load: Loads the model; nil when it cannot.
    @preconcurrency
    public init(load: @escaping @Sendable () -> sending (any WordPredicting)?) {
        self.load = load
    }

    /// Nothing ahead of a query: the warm-up is for Apple's on-phone model (REQ-FB-11, D-273).
    nonisolated public func prewarm() {
        // Nothing: the model loads on first use (REQ-FB-5).
    }

    /// Whether the model is loaded, loading it if it is not yet (REQ-FB-5).
    ///
    /// - Returns: True when it is.
    public func isAvailable() -> Bool {
        loaded() != nil
    }

    /// Predicts each word of the query on its own and joins them (REQ-FB-2, D-260, D-261).
    ///
    /// - Parameter query: The query.
    /// - Returns: One record of kind `word`, spelled as the query, or `.invalid` when an answer
    ///   cannot be read, or `.nothing`.
    public func reply(to query: String) -> EngineReply {
        let words = SmallModelWords.words(of: query)
        guard let model = loaded(), !words.isEmpty else {
            return .nothing
        }
        var answers: [String] = []
        for word in words {
            guard let answer = model.predict(word: word) else {
                return .nothing
            }
            answers.append(answer)
        }
        guard let american = try? MisakiReader.read(words: answers) else {
            return .invalid
        }
        let spelling = query.trimmingCharacters(in: .whitespaces)
        guard
            let record = try? Record(
                spelling: spelling,
                kind: .word,
                pronunciations: [RecordPronunciation(ipa: american.text, reviewed: false)]
            )
        else {
            return .nothing
        }
        return .records([record])
    }

    /// Predicts the query on the first attempt only: the model gives the same answer every
    /// time, so a retry would only repeat it (REQ-FB-9 asks at most once more).
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - attempt: 0 for the first ask, 1 for the retry.
    /// - Returns: The reply; `.nothing` for a retry.
    public func reply(to query: String, attempt: Int) -> EngineReply {
        guard attempt == 0 else {
            return .nothing
        }
        return reply(to: query)
    }

    /// The model, loaded if it is not yet.
    ///
    /// - Returns: The model, or nil when it cannot be loaded.
    private func loaded() -> (any WordPredicting)? {
        if predictor == nil {
            predictor = load()
        }
        return predictor
    }
}
