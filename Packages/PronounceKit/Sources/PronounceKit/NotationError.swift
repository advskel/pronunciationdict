/// Why a reader rejected a string written in another notation (`03` §3).
///
/// A reader never guesses: an input it cannot read is rejected with one of these.
public enum NotationError: Error, Sendable, Hashable {
    /// A Misaki symbol used only for British English (REQ-CONV-2).
    case britishOnlySymbol(String)

    /// The phonemes read could not be normalized (REQ-IPA-8).
    case invalid(IPAError)

    /// A parenthesis that is nested, empty, or never closed (REQ-CONV-1).
    case malformedOptionalPart

    /// More readings than P-CONV-1 allows; it carries the number the parts would give.
    case tooManyReadings(Int)

    /// A slash or bracket around the string without its partner at the other end (REQ-CONV-1).
    case unmatchedDelimiter

    /// A symbol or token the notation's table does not hold.
    ///
    /// It is the symbol itself, so that the pipeline can count rejections by symbol (`05` §6).
    case unreadableSymbol(String)
}
