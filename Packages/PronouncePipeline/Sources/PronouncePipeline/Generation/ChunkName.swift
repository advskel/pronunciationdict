/// A chunk's name, such as `places-1`: its list and its number in that list (D-323).
internal struct ChunkName: Hashable, Sendable, CustomStringConvertible {
    /// What joins the list and the number.
    private static let separator: Character = "-"

    /// The list.
    internal let list: GapList

    /// The number, from 1.
    internal let number: Int

    /// The name as files carry it.
    internal var description: String { "\(list.rawValue)\(Self.separator)\(number)" }

    /// Makes a name.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - number: The number, from 1.
    internal init(list: GapList, number: Int) {
        self.list = list
        self.number = number
    }

    /// Reads a name, such as `given-names-12`, failing when the text is not a list's name, a
    /// hyphen, and a number from 1.
    ///
    /// - Parameter text: The text.
    internal init?(_ text: String) {
        guard let cut = text.lastIndex(of: Self.separator),
            let parsedList = GapList(rawValue: String(text[..<cut])),
            let parsedNumber = Int(text[text.index(after: cut)...]), parsedNumber > 0,
            String(parsedNumber) == text[text.index(after: cut)...]
        else {
            return nil
        }
        self.init(list: parsedList, number: parsedNumber)
    }
}
