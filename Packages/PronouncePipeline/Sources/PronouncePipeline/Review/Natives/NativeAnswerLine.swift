import Foundation

/// One line a reviewer writes for the list `natives` (REQ-REV-16): `12|0` when every spelling is
/// right, or `12|b` or `12|a,c` with the letters of the wrong ones.
internal struct NativeAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `n`.
        case number = "n"

        /// `wrong`.
        case wrong = "wrong"
    }

    /// The answer that finds nothing wrong.
    private static let allRight = "0"

    /// The line's number.
    internal let number: Int

    /// The places of the wrong spellings, from 0.
    internal let wrong: [Int]

    /// Reads an answer.
    ///
    /// - Parameter text: The line.
    /// - Returns: The answer, or nil for a line that is none.
    internal static func read(_ text: String) -> Self? {
        guard let short = short(text) else {
            return nil
        }
        guard short.answer != allRight else {
            return Self(number: short.number, wrong: [])
        }
        let letters = short.answer.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let places = letters.compactMap { letter in
            NativeLine.letters.firstIndex { String($0) == letter }
        }
        guard places.count == letters.count, Set(places).count == places.count else {
            return nil
        }
        return Self(number: short.number, wrong: places)
    }
}
