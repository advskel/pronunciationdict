import Foundation

/// A pronunciation in a language other than American English, stored as its source gives it.
///
/// It follows REQ-IPA-9, and is never normalized, respelled, or spoken.
public struct OriginalIPA: Sendable, Hashable, CustomStringConvertible {
    /// The space between words (D-82).
    private static let space: Unicode.Scalar = " "

    /// The pronunciation, in Unicode NFC.
    public let text: String

    /// The pronunciation, in Unicode NFC.
    public var description: String { text }

    /// Checks a source's string against REQ-IPA-9.
    ///
    /// The chart's letters and marks only, in words that each hold a letter, with one space
    /// between words (D-82), and at most P-ENT-6 characters (D-83). Nothing is changed but the
    /// Unicode normal form.
    ///
    /// - Parameter text: The string, without slashes or brackets.
    /// - Throws: `OriginalIPAError` when the string breaks a rule.
    public init(_ text: String) throws(OriginalIPAError) {
        let composed = text.precomposedStringWithCanonicalMapping
        // Words are split scalar by scalar, so that a mark standing on a space cannot hide it.
        let words = composed.decomposedStringWithCanonicalMapping.unicodeScalars
            .split(separator: Self.space, omittingEmptySubsequences: false)
        for word in words {
            if let refused = OriginalIPACharacters.firstRefused(in: word) {
                throw .disallowedSymbol(String(refused))
            }
        }
        let haveLetter = words.map { $0.contains(where: OriginalIPACharacters.isLetter) }
        guard haveLetter.contains(true) else {
            throw .empty
        }
        guard !words.contains(where: \.isEmpty) else {
            throw .misplacedSpace
        }
        guard !haveLetter.contains(false) else {
            throw .wordWithoutLetter
        }
        guard composed.count <= KitConstants.longestOriginalIPA else {
            throw .tooLong(composed.count)
        }
        self.text = composed
    }
}
