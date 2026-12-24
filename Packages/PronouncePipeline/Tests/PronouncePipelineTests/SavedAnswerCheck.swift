import Foundation
import PronounceKit

@testable import PronouncePipeline

/// Judges a saved answer of `order` or `say` by the rules `check-review` judged it by
/// (REQ-REV-3, REQ-REV-6, REQ-REV-13).
///
/// The line it answered is not in git. So a line is made that the answer fits, the answer is
/// written as a subagent writes one, and `SpellingRules` must keep exactly what is saved.
internal enum SavedAnswerCheck {
    /// The use that a meaning with an explainer has; which one says nothing here.
    private static let sense = ["noun"]

    /// Whether an answer keeps the rules.
    ///
    /// - Parameter answer: The saved answer.
    /// - Returns: False when `check-review` would have refused it or saved something else.
    /// - Throws: An error if the line or the answer to it cannot be made.
    internal static func keepsRules(_ answer: SpellingAnswer) throws -> Bool {
        guard answer.key == SpellingKeys.searchKey(answer.key) else {
            return false
        }
        let named =
            answer.order + answer.fixes.map(\.meaning)
            + (Array(answer.sounds.keys) + answer.uses.keys).map { Int($0) ?? 0 }
        guard !named.isEmpty || !answer.additions.isEmpty || !answer.doubts.isEmpty else {
            return true
        }
        guard named.allSatisfy({ $0 > 0 }) else {
            return false
        }
        // An order needs two meanings; each stands at its own place, so its number is its place.
        let places = 1...max(named.max() ?? 0, 1 + 1)
        let sounds = Array(Set(answer.sounds.values).union(answer.doubts))
        let line: [String: Any] = [
            "spelling": answer.key, "fingerprint": answer.fingerprint, "popularity": 0,
            "sounds": sounds, "more": 0, "definitions": "",
            "meanings": places.map { meaning(at: $0, for: answer) },
        ]
        let letters = Dictionary(
            uniqueKeysWithValues: sounds.enumerated().map { ($1, OrderQuestion.letter($0)) })
        var given: [String: Any] = [
            "n": 1, "order": answer.order, "use": answer.uses,
            "say": answer.sounds.compactMapValues { letters[$0] },
            "doubt": answer.doubts.compactMap { letters[$0] },
        ]
        given["fix"] = try json(of: answer.fixes)
        given["add"] = try json(of: answer.additions)
        let question: OrderQuestion = try read(line)
        var saved = answer
        // The pronunciation the reviewer expects is no part of these rules.
        saved.ipa = nil
        return (try? SpellingRules(question: question).kept(read(given))) == saved
    }

    /// A meaning that an answer fits, of another kind than a fix gives it.
    ///
    /// - Parameters:
    ///   - place: Its place.
    ///   - answer: The answer.
    /// - Returns: The meaning, as JSON.
    private static func meaning(at place: Int, for answer: SpellingAnswer) -> [String: Any] {
        let fix = answer.fixes.first { $0.meaning == place }
        let word = EntryKind.word.code
        // A series alone corrects what is fiction already.
        let own =
            fix?.kind == nil && fix?.series != nil
            ? EntryKind.fiction.code : fix?.kind == word ? EntryKind.name.code : word
        return [
            "place": place, "kind": own, "spelling": "", "context": "", "isDetailFromAI": false,
            "sense": answer.uses[String(place)] == nil ? [] : sense, "sounds": [Int](),
        ]
    }

    /// Values as JSON objects.
    ///
    /// - Parameter values: The values.
    /// - Returns: The objects.
    /// - Throws: An error of the encoder.
    private static func json(of values: [some Encodable]) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(values))
    }

    /// Reads a value from a JSON object.
    ///
    /// - Parameter object: The object.
    /// - Returns: The value.
    /// - Throws: An error of the decoder.
    private static func read<Value: Decodable>(_ object: [String: Any]) throws -> Value {
        try JSONDecoder().decode(
            Value.self, from: JSONSerialization.data(withJSONObject: object))
    }
}
