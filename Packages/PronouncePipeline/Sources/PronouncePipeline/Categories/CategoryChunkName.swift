/// The name of a category chunk, `<list>-<number>`, as its files are named (REQ-CAT-2).
internal struct CategoryChunkName: Sendable, Hashable, Comparable, CustomStringConvertible {
    /// What separates the list from the number.
    private static let separator: Character = "-"

    /// The list.
    internal let list: CategoryQuestion.List

    /// The number, from 1.
    internal let number: Int

    /// The name as the files have it, such as `topics-3`.
    internal var description: String { "\(list.rawValue)\(Self.separator)\(number)" }

    /// Makes a name.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - number: The number.
    internal init(list: CategoryQuestion.List, number: Int) {
        self.list = list
        self.number = number
    }

    /// Reads a name.
    ///
    /// - Parameter text: The text, such as `topics-3`; nil is given for any other.
    internal init?(_ text: String) {
        guard let cut = text.lastIndex(of: Self.separator),
            let parsedList = CategoryQuestion.List(rawValue: String(text[..<cut])),
            let parsedNumber = Int(text[text.index(after: cut)...]), parsedNumber > 0,
            String(parsedNumber) == text[text.index(after: cut)...]
        else {
            return nil
        }
        self.init(list: parsedList, number: parsedNumber)
    }

    /// Orders names by list, then by number.
    ///
    /// - Parameters:
    ///   - lhs: One name.
    ///   - rhs: Another.
    /// - Returns: True when `lhs` comes first.
    internal static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.list != rhs.list ? lhs.list.rawValue < rhs.list.rawValue : lhs.number < rhs.number
    }
}
