/// How a possessive is told from its spelling, for the merge and for the lookup (REQ-MRG-11,
/// REQ-FLOW-10).
extension SpellingKeys {
    /// The letter a possessive ends in, before or after its apostrophe.
    private static let possessiveLetter: Character = "s"

    /// How many characters end a possessive: the letter and the apostrophe.
    private static let possessiveEndingLength = 2

    /// Whether a spelling is written as a possessive: it ends in an s and an apostrophe, in
    /// either order.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True for *abbott's*, *texas'*, and *'s*, and for the contraction *it's*.
    public static func isPossessive(_ spelling: String) -> Bool {
        let ending = spelling.lowercased().suffix(possessiveEndingLength)
        guard ending.count == possessiveEndingLength, let first = ending.first,
            let last = ending.last
        else {
            return false
        }
        return first == possessiveLetter && isApostrophe(last)
            || isApostrophe(first) && last == possessiveLetter
    }

    /// Whether a spelling is a contraction that is written as a possessive is, such as *it's*
    /// (P-MRG-1).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True for each contraction of P-MRG-1, in any case.
    public static func isContraction(_ spelling: String) -> Bool {
        KitConstants.contractions.contains(plainApostrophes(spelling).lowercased())
    }
}
