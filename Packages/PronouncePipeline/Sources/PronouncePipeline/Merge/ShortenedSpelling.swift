import PronounceKit

/// The possessives and clipped words of REQ-IMP-5: spellings that are a shortened or inflected
/// form of another word (D-108, D-238).
internal enum ShortenedSpelling {
    /// The letter that ends a possessive after its apostrophe.
    private static let possessiveLetter: Character = "s"

    /// Whether a spelling is a possessive, such as *all's* or *james'*, or a clipped word, such as
    /// *'bout* or *walkin'*: it ends in an apostrophe and s, or starts or ends with an apostrophe.
    ///
    /// The apostrophes are those of P-KEY-2, which `PronounceKit` knows (REQ-PIPE-4).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True for a possessive or a clipped word.
    internal static func isPossessiveOrClipped(_ spelling: String) -> Bool {
        guard let first = spelling.first, let last = spelling.last else {
            return false
        }
        let beforeLast = spelling.dropLast().last
        let isPossessive =
            last == possessiveLetter && beforeLast.map(SpellingKeys.isApostrophe) == true
        return SpellingKeys.isApostrophe(first) || SpellingKeys.isApostrophe(last) || isPossessive
    }
}
