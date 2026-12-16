import Foundation

/// Why a reader rejected a string written in another notation (`03` §3).
///
/// A reader never guesses: an input it cannot read is rejected with one of these.
public enum NotationError: Error, Sendable, Hashable {
    /// A Misaki symbol used only for British English (REQ-CONV-2).
    case britishOnlySymbol(String)

    /// A respelling has a hyphen with no syllable on one side of it (`03` §3.6).
    case emptySyllable

    /// The phonemes read could not be normalized (REQ-IPA-8).
    case invalid(IPAError)

    /// A parenthesis that is nested, empty, or never closed (REQ-CONV-1).
    case malformedOptionalPart

    /// A respelling syllable mixes capitals and small letters, so its stress cannot be told
    /// (`03` §3.6): the syllable.
    case mixedCaseSyllable(String)

    /// A partial pronunciation: a Wikipedia variant with omitted syllables (D-161).
    case partialPronunciation

    /// More readings than P-CONV-1 allows; it carries the number the parts would give, or
    /// `Int.max` when that number is too large to hold (R1-15).
    case tooManyReadings(Int)

    /// A slash or bracket around the string without its partner at the other end (REQ-CONV-1).
    case unmatchedDelimiter

    /// A respelling syllable whose letters the key reads but that no English syllable is
    /// (`03` §3.6, D-197): two vowels in one syllable (*SHAUN*, *LEE-sə*), or an h after a
    /// consonant it cannot follow (*who-lee-AHN*, *SH-HOW*). It is the syllable as written.
    case unreadableSyllable(String)

    /// A symbol or token the notation's table does not hold.
    ///
    /// It is the symbol itself, so that the pipeline can count rejections by symbol (`05` §6).
    case unreadableSymbol(String)

    /// The general categories of the marks that a letter carries after it.
    private static let markCategories: Set<Unicode.GeneralCategory> = [
        .nonspacingMark, .spacingMark, .enclosingMark,
    ]

    /// The rejection of a letter the table does not hold, named as the source wrote it.
    ///
    /// A reader splits its text into letters and marks first, so that ç arrives as c and a
    /// cedilla. The letter is named with the marks that follow it, composed again, so that the
    /// count by symbol shows ç, not c (REQ-CONV-1, REQ-CONV-2, R1-17).
    ///
    /// - Parameters:
    ///   - scalars: The text, split into letters and marks.
    ///   - index: Where the letter stands.
    /// - Returns: `unreadableSymbol` with the letter and its marks.
    internal static func unreadableLetter(in scalars: [Unicode.Scalar], at index: Int) -> Self {
        var symbol = String.UnicodeScalarView([scalars[index]])
        var next = index + 1
        while next < scalars.count, isMark(scalars[next]) {
            symbol.append(scalars[next])
            next += 1
        }
        return .unreadableSymbol(String(symbol).precomposedStringWithCanonicalMapping)
    }

    /// Whether a scalar is a mark that the letter before it carries.
    ///
    /// - Parameter scalar: The scalar.
    /// - Returns: True for a combining mark of any kind.
    private static func isMark(_ scalar: Unicode.Scalar) -> Bool {
        markCategories.contains(scalar.properties.generalCategory)
    }
}
