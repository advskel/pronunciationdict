/// A source's own reference for one pronunciation, such as the title of the Wikipedia article
/// that gives it (REQ-DB-10, D-92).
public struct SourceReference: Sendable, Hashable, Comparable {
    /// The source the reference belongs to.
    public let source: SourceCode

    /// The reference itself, never empty.
    public let text: String

    /// Makes a reference.
    ///
    /// - Parameters:
    ///   - source: The source it belongs to.
    ///   - text: The reference, such as an article's title.
    public init(source: SourceCode, text: String) {
        self.source = source
        self.text = text
    }

    /// Orders references by source code, then by text, so that a list of them has one order.
    ///
    /// - Parameters:
    ///   - lhs: One reference.
    ///   - rhs: Another reference.
    /// - Returns: True when `lhs` comes first.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.source.rawValue, lhs.text) < (rhs.source.rawValue, rhs.text)
    }
}
