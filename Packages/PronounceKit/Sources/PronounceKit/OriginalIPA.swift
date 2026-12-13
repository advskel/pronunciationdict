import Foundation

/// A pronunciation in a language other than American English, stored as its source gives it.
///
/// It follows REQ-IPA-9, and is never normalized, respelled, or spoken.
public struct OriginalIPA: Sendable, Hashable, CustomStringConvertible {
    /// The pronunciation, in Unicode NFC.
    public let text: String

    /// The pronunciation, in Unicode NFC.
    public var description: String { text }

    /// Checks a source's string against REQ-IPA-9.
    ///
    /// The chart's letters and marks only, one space between words (D-82), at most P-ENT-6
    /// characters (D-83). Nothing is changed but the
    /// Unicode normal form.
    ///
    /// - Parameter text: The string, without slashes or brackets.
    /// - Throws: `OriginalIPAError` when the string breaks a rule.
    public init(_ text: String) throws(OriginalIPAError) {
        let composed = text.precomposedStringWithCanonicalMapping
        let scalars = composed.decomposedStringWithCanonicalMapping.unicodeScalars
        for scalar in scalars where scalar != " " && !OriginalIPACharacters.allows(scalar) {
            throw .disallowedSymbol(String(scalar))
        }
        guard scalars.contains(where: OriginalIPACharacters.isLetter) else {
            throw .empty
        }
        if composed.hasPrefix(" ") || composed.hasSuffix(" ") || composed.contains("  ") {
            throw .misplacedSpace
        }
        guard composed.count <= KitConstants.longestOriginalIPA else {
            throw .tooLong(composed.count)
        }
        self.text = composed
    }
}
