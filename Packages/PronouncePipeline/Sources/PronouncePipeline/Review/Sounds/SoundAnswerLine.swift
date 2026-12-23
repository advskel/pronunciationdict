import Foundation

/// One line a second reviewer writes for the list `sounds` (REQ-REV-15).
internal struct SoundAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `ipa`.
        case ipa = "ipa"

        /// `right`.
        case marks = "right"

        /// `n`.
        case number = "n"
    }

    /// What an answer writes when no pronunciation of the line is right.
    private static let noneMark = "0"

    /// What may stand around the IPA.
    private static let slashes = CharacterSet(charactersIn: "/")

    /// What may stand between two letters.
    private static let between: Set<Character> = [",", " "]

    /// The line's number.
    internal let number: Int

    /// The letters of the right pronunciations as they were written, or `0` for none.
    private let marks: String

    /// The right pronunciation, where the reviewer finds none of the line's right and knows it.
    internal let ipa: String?

    /// The letters of the right pronunciations, the more usual first; none for `0`.
    internal var letters: [String] {
        marks == Self.noneMark
            ? [] : marks.filter { !Self.between.contains($0) }.map { String($0) }
    }

    /// Reads an answer: `12|ab`, `12|0`, or `12|0|ˈlɛtəs`, or the same as a JSON object.
    ///
    /// - Parameter text: The line.
    /// - Returns: The answer, or nil for a line that is none.
    internal static func read(_ text: String) -> Self? {
        let cells = text.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let first = cells.first, let line = Int(first) else {
            return json(text)
        }
        let rest = cells.dropFirst()
        guard let named = rest.first, !named.isEmpty, rest.count <= 1 + 1 else {
            return nil
        }
        let own = rest.count > 1 ? rest.last?.trimmingCharacters(in: slashes) : nil
        return Self(number: line, marks: named, ipa: own?.isEmpty == false ? own : nil)
    }
}
