import Testing

/// One row of the folding table of `03` §7: a spelling and its keys.
internal struct FoldingVector: Sendable, CustomTestStringConvertible {
    /// The spelling.
    internal let spelling: String

    /// Its search key (REQ-KEY-1).
    internal let searchKey: String

    /// Its alternate key, if it has one (REQ-KEY-3).
    internal let alternateKey: String?

    /// Its merge key (REQ-KEY-4).
    internal let mergeKey: String

    /// The row as the suite prints it.
    internal var testDescription: String {
        let alternate = alternateKey.map { ", and \($0)" } ?? ""
        return "\(spelling) → \(searchKey)\(alternate) | \(mergeKey)"
    }

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - searchKey: Its search key.
    ///   - alternateKey: Its alternate key, or nil.
    ///   - mergeKey: Its merge key.
    internal init(
        _ spelling: String, _ searchKey: String, _ alternateKey: String?, _ mergeKey: String
    ) {
        self.spelling = spelling
        self.searchKey = searchKey
        self.alternateKey = alternateKey
        self.mergeKey = mergeKey
    }
}
