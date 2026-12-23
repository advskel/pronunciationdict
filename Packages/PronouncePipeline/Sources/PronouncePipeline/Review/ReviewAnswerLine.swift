import Foundation

/// A subagent's answer to one line of a review chunk (REQ-REV-2).
internal protocol ReviewAnswerLine: Decodable, Sendable {
    /// The line's number, from 1.
    var number: Int { get }

    /// Reads an answer as the subagent wrote it.
    ///
    /// - Parameter text: One line of an answer part.
    /// - Returns: The answer, or nil for a line that is none.
    static func read(_ text: String) -> Self?
}

/// How an answer is read: as a JSON object, and in some lists in a shorter form too.
extension ReviewAnswerLine {
    /// Reads an answer written as a JSON object, as every list allows.
    ///
    /// - Parameter text: The line.
    /// - Returns: The answer, or nil for a line that is none.
    internal static func json(_ text: String) -> Self? {
        try? JSONDecoder().decode(Self.self, from: Data(text.utf8))
    }

    /// Reads an answer, a JSON object unless the list has a shorter form too.
    ///
    /// - Parameter text: The line.
    /// - Returns: The answer, or nil for a line that is none.
    internal static func read(_ text: String) -> Self? {
        json(text)
    }

    /// The two cells of an answer in the short form, `<number>|<answer>`, which most answers of
    /// `say` and `looks` need (REQ-REV-7, REQ-REV-10): a JSON object costs twice its length.
    ///
    /// - Parameter text: The line.
    /// - Returns: The line's number and the answer, or nil for a line in another form.
    internal static func short(_ text: String) -> (number: Int, answer: String)? {
        guard let bar = text.firstIndex(of: "|"),
            let number = Int(text[..<bar].trimmingCharacters(in: .whitespaces))
        else {
            return nil
        }
        let answer = text[text.index(after: bar)...].trimmingCharacters(in: .whitespaces)
        return answer.isEmpty || answer.contains("|") ? nil : (number, answer)
    }
}
