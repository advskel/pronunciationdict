/// Why a string is not a valid original-language pronunciation (REQ-IPA-9).
public enum OriginalIPAError: Error, Sendable, Hashable {
    /// A character outside the allowed set (D-82).
    ///
    /// It is the symbol itself, so that the pipeline can count rejections by symbol.
    case disallowedSymbol(String)

    /// The string is empty, or has no letter.
    case empty

    /// A space at either end, or two spaces in a row: words are parted by one space (D-82).
    case misplacedSpace

    /// The string is longer than P-ENT-6 characters (D-83); it carries the length found.
    case tooLong(Int)

    /// A word has marks but no letter (D-82).
    case wordWithoutLetter
}
